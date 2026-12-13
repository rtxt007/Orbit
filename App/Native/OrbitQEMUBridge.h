#pragma once
#include <stdint.h>
// Private embedding boundary for UTM's patched, interpreter-only QEMU framework.
// No runtime download or JIT entitlement is used by this build.
int OrbitQEMUStart(const char *libraryPath, int argc, const char * const *argv);
int OrbitQEMUState(void);
const char *OrbitQEMUError(void);
uint64_t OrbitPhysicalFootprint(void);
