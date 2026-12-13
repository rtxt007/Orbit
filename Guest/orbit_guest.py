#!/usr/bin/env python3
"""Local virtio-serial bridge. Runs only inside the guest, never on the iPhone host."""
import json
import os
from pathlib import Path
import selectors
import signal
import subprocess
import time

MAX_BYTES = 65_536
ROOT = Path("/home/orbit")

def safe_path(relative, root=ROOT):
    if not relative or relative.startswith("/") or "\\" in relative or ".." in Path(relative).parts:
        raise ValueError("File must remain inside /home/orbit")
    base = root.resolve()
    candidate = (base / relative).resolve()
    if candidate == base or base not in candidate.parents:
        raise ValueError("File must remain inside /home/orbit")
    return candidate

def run_command(command):
    if not command or len(command.encode()) > MAX_BYTES:
        raise ValueError("Invalid command")
    # Drop privileges for arbitrary commands. No host shell or host filesystem is exposed.
    process = subprocess.Popen(["su", "-s", "/bin/sh", "orbit", "-c", command], cwd=ROOT,
                               stdout=subprocess.PIPE, stderr=subprocess.STDOUT, start_new_session=True)
    output = bytearray()
    selector = selectors.DefaultSelector()
    selector.register(process.stdout, selectors.EVENT_READ)
    deadline = time.monotonic() + 30
    try:
        while selector.get_map():
            if time.monotonic() >= deadline:
                raise TimeoutError("Command exceeded 30 seconds; inspect partial effects before retrying")
            for key, _ in selector.select(timeout=0.2):
                block = os.read(key.fd, 4096)
                if not block:
                    selector.unregister(key.fileobj)
                else:
                    output.extend(block)
                    if len(output) > MAX_BYTES:
                        raise ValueError("Command output exceeded 64 KiB; inspect effects before retrying")
        code = process.wait(timeout=max(0.1, deadline-time.monotonic()))
        return f"exit={code}\n" + output.decode("utf-8", errors="replace")
    finally:
        selector.close()
        if process.poll() is None:
            os.killpg(process.pid, signal.SIGKILL)
            process.wait()
        process.stdout.close()

def dispatch(request, nonce, root=ROOT, command_runner=run_command):
    response = {"id": request.get("id"), "nonce": nonce}
    try:
        if request.get("nonce") != nonce:
            raise ValueError("Session nonce mismatch")
        kind = request.get("kind")
        if kind == "ping":
            response["output"] = "ready"
        elif kind == "command":
            response["output"] = command_runner(request.get("value", ""))
        elif kind == "readFile":
            path = safe_path(request.get("target", ""), root)
            with path.open("rb") as file:
                data = file.read(MAX_BYTES+1)
            if len(data) > MAX_BYTES:
                raise ValueError("File exceeds 64 KiB read limit")
            response["output"] = data.decode("utf-8")
        elif kind == "writeFile":
            path = safe_path(request.get("target", ""), root)
            data = request.get("value", "").encode("utf-8")
            if len(data) > MAX_BYTES:
                raise ValueError("File exceeds 64 KiB write limit")
            # Never silently overwrite an existing file in the first feasibility build.
            with path.open("xb") as file:
                file.write(data)
                file.flush()
                os.fsync(file.fileno())
            if hasattr(os, "geteuid") and os.geteuid() == 0:
                import pwd
                user = pwd.getpwnam("orbit")
                os.chown(path, user.pw_uid, user.pw_gid)
            response["output"] = f"Saved {request['target']}"
        else:
            raise ValueError("Unsupported guest tool")
    except Exception as error:
        response["error"] = str(error)
    return response

def main():
    nonce = next((p.split("=", 1)[1] for p in Path("/proc/cmdline").read_text().split() if p.startswith("orbit_nonce=")), None)
    if not nonce:
        raise RuntimeError("Host session nonce missing")
    device = Path("/dev/virtio-ports/org.orbit.agent")
    while not device.exists():
        if Path("/dev/vport0p1").exists():
            device = Path("/dev/vport0p1")
            break
        time.sleep(0.25)
    with device.open("r+b", buffering=0) as port:
        buffer = bytearray()
        while True:
            block = port.read(4096)
            if not block:
                time.sleep(0.1)
                continue
            buffer.extend(block)
            if len(buffer) > 131_072:
                raise RuntimeError("Oversized guest request")
            while b"\n" in buffer:
                line, _, rest = buffer.partition(b"\n")
                buffer = bytearray(rest)
                try:
                    request = json.loads(line)
                    if not isinstance(request, dict):
                        raise ValueError("Expected object")
                    result = dispatch(request, nonce)
                except Exception as error:
                    result = {"id": None, "nonce": nonce, "error": str(error)}
                port.write(json.dumps(result, ensure_ascii=True).encode()+b"\n")

if __name__ == "__main__":
    main()
