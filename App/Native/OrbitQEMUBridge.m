#import "OrbitQEMUBridge.h"
#import <Foundation/Foundation.h>
#include <dlfcn.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <string.h>
#include <mach/mach.h>

static atomic_int runtimeState = 0; // 0=not launched, 1=starting, 2=running, 3=exited, 4=failed
static pthread_t runtimeThread;
static void *runtimeHandle;
static int (*initializeQEMU)(int, const char *[], const char *[]);
static void (*runQEMU)(void);
static void (*cleanupQEMU)(void);
static char *lastError;
static char **arguments;
static int argumentCount;

static void *runComputer(void *unused) {
    @autoreleasepool {
        const char *environment[] = { NULL };
        int status = initializeQEMU(argumentCount, (const char **)arguments, environment);
        if (status != 0) { atomic_store(&runtimeState, 4); return NULL; }
        atomic_store(&runtimeState, 2);
        runQEMU();
        cleanupQEMU();
        atomic_store(&runtimeState, 3);
        // Intentionally keep the library loaded. QEMU is process-global and cannot be restarted safely.
        return NULL;
    }
}

int OrbitQEMUStart(const char *libraryPath, int argc, const char * const *argv) {
    if (atomic_load(&runtimeState) != 0 || !libraryPath || argc < 1 || argc > 128) return -1;
    runtimeHandle = dlopen(libraryPath, RTLD_NOW | RTLD_LOCAL);
    if (!runtimeHandle) { lastError = strdup(dlerror()); return -2; }
    initializeQEMU = dlsym(runtimeHandle, "qemu_init");
    runQEMU = dlsym(runtimeHandle, "qemu_main_loop");
    cleanupQEMU = dlsym(runtimeHandle, "qemu_cleanup");
    if (!initializeQEMU || !runQEMU || !cleanupQEMU) {
        lastError = strdup("The runtime lacks the UTM QEMU embedding symbols.");
        dlclose(runtimeHandle); runtimeHandle = NULL; return -3;
    }
    arguments = calloc((size_t)argc + 1, sizeof(char *));
    if (!arguments) return -4;
    for (int index = 0; index < argc; index++) {
        arguments[index] = strdup(argv[index]);
        if (!arguments[index]) return -4;
    }
    argumentCount = argc;
    // UTM's embedding boundary likewise traps exit() from its QEMU thread. A fatal
    // abort or memory pressure can still terminate the app; checkpoints handle recovery.
    if (atexit_b(^{
        if (pthread_equal(pthread_self(), runtimeThread)) {
            atomic_store(&runtimeState, 4);
            pthread_exit(NULL);
        }
    }) != 0) return -5;
    atomic_store(&runtimeState, 1);
    if (pthread_create(&runtimeThread, NULL, runComputer, NULL) != 0) {
        atomic_store(&runtimeState, 4); return -6;
    }
    return 0;
}
int OrbitQEMUState(void) { return atomic_load(&runtimeState); }
const char *OrbitQEMUError(void) { return lastError ? lastError : "Embedded QEMU could not start. Inspect the runtime manifest and dependencies."; }
uint64_t OrbitPhysicalFootprint(void) {
    task_vm_info_data_t info;
    mach_msg_type_number_t count = TASK_VM_INFO_COUNT;
    kern_return_t result = task_info(mach_task_self(), TASK_VM_INFO, (task_info_t)&info, &count);
    return result == KERN_SUCCESS ? info.phys_footprint : 0;
}
