#!/usr/bin/env python3
"""Extract official UTM SE build-time dependencies. No executable code is downloaded by the app."""
import argparse
import hashlib
import json
from pathlib import Path, PurePosixPath
import plistlib
import shutil
import tempfile
import zipfile

UTM_REVISION = "3d4b8d8cb1ce93a8b1a9610695c12487685f0c15"

def digest(path):
    value = hashlib.sha256()
    with path.open("rb") as file:
        for block in iter(lambda: file.read(1024*1024), b""):
            value.update(block)
    return value.hexdigest()

def safe_extract(archive, destination):
    with zipfile.ZipFile(archive) as zip_file:
        total = 0
        for info in zip_file.infolist():
            path = PurePosixPath(info.filename)
            if path.is_absolute() or ".." in path.parts or "\\" in info.filename:
                raise ValueError("Unsafe runtime archive path")
            if (info.external_attr >> 16) & 0o170000 == 0o120000:
                raise ValueError("Runtime archive symlinks need a separately audited staging path")
            total += info.file_size
            if total > 4*1024**3:
                raise ValueError("Runtime archive exceeds 4 GiB extraction budget")
        zip_file.extractall(destination)

def stage(ipa, expected_hash, guest_boot, output):
    if len(expected_hash) != 64 or digest(ipa) != expected_hash.lower():
        raise ValueError("UTM SE IPA checksum mismatch")
    if output.exists():
        raise ValueError("Use an empty Runtime destination; staging never overwrites an existing runtime")
    with tempfile.TemporaryDirectory() as directory:
        unpacked = Path(directory)
        safe_extract(ipa, unpacked)
        apps = list((unpacked / "Payload").glob("*.app"))
        if len(apps) != 1:
            raise ValueError("Expected exactly one UTM SE app")
        app = apps[0]
        info = plistlib.loads((app / "Info.plist").read_bytes())
        if "UTM-SE" not in info.get("CFBundleIdentifier", ""):
            raise ValueError("Only the interpreter-only UTM SE artifact is accepted")
        framework = app / "Frameworks/qemu-x86_64-softmmu.framework/qemu-x86_64-softmmu"
        if not framework.is_file() or not (app / "qemu").is_dir():
            raise ValueError("The release lacks the expected x86_64 guest runtime or firmware data")
        for name in ["vmlinuz-virt", "initramfs-virt"]:
            if not (guest_boot/name).is_file():
                raise ValueError("Guest boot artifacts missing: " + name)
        output.mkdir(parents=True)
        (output / "Frameworks").mkdir()
        # Preserve all non-QEMU dependency frameworks; prune only other guest CPU targets.
        # Dependency closure/architectures are checked by the macOS build script.
        for item in (app / "Frameworks").iterdir():
            if item.name.startswith("qemu-") and item.name != "qemu-x86_64-softmmu.framework":
                continue
            destination = output / "Frameworks" / item.name
            if item.is_dir(): shutil.copytree(item, destination)
            else: shutil.copy2(item, destination)
        shutil.copytree(app / "qemu", output / "qemu")
        shutil.copytree(guest_boot, output / "GuestBoot")
        notices = output / "UpstreamNotices"
        notices.mkdir()
        for item in app.rglob("*Acknowledg*"):
            if item.is_file(): shutil.copy2(item, notices/item.name)
        provenance = {"utmSourceRevision": UTM_REVISION, "sourceArtifact": ipa.name, "sha256": expected_hash,
                      "bundleIdentifier": info["CFBundleIdentifier"], "version": info.get("CFBundleShortVersionString"),
                      "backend": "UTM SE interpreter / guest x86_64 / host iOS arm64",
                      "bootFiles": {p.name:digest(p) for p in guest_boot.iterdir() if p.is_file()},
                      "verification": "staged only; not compiled, booted, signed or device-tested"}
        (output / "runtime-provenance.json").write_text(json.dumps(provenance, indent=2))

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--ipa", type=Path, required=True)
    parser.add_argument("--sha256", required=True)
    parser.add_argument("--guest-boot", type=Path, required=True)
    parser.add_argument("--output", type=Path, default=Path("Runtime"))
    args = parser.parse_args()
    stage(args.ipa, args.sha256, args.guest_boot, args.output)
    print("Staged interpreter runtime. Native dependency/load/boot validation still required.")
