#!/usr/bin/env python3
"""Inspect iOS Mach-O metadata without executing the downloaded emulator."""
import argparse
import json
from pathlib import Path
import plistlib
import struct
import zipfile
from stage_runtime import digest

def macho(data):
    if data[:4] != b"\xcf\xfa\xed\xfe":
        raise ValueError("Expected a thin little-endian 64-bit Mach-O binary")
    _, cpu, subtype, filetype, count, size, flags, _ = struct.unpack_from("<8I", data)
    offset, dependencies, platform = 32, [], None
    for _ in range(count):
        command, length = struct.unpack_from("<II", data, offset)
        if length < 8 or offset+length > len(data):
            raise ValueError("Invalid Mach-O load command")
        if command in (0xC, 0x80000018, 0x8000001F, 0x20, 0x80000023):
            name_offset = struct.unpack_from("<I", data, offset+8)[0]
            dependencies.append(data[offset+name_offset:offset+length].split(b"\0")[0].decode())
        if command == 0x32:
            platform = struct.unpack_from("<I", data, offset+8)[0]
        elif command == 0x25:
            platform = 2
        offset += length
    return {"cpuType": cpu, "arm64": cpu == 0x0100000C, "platform": platform, "iOSDevice": platform == 2, "dependencies": dependencies}

def inspect(ipa, expected):
    actual = digest(ipa)
    if actual != expected:
        raise ValueError("Runtime checksum did not match the published release digest")
    with zipfile.ZipFile(ipa) as archive:
        names = archive.namelist()
        app = next(name[:-len("Info.plist")] for name in names if name.startswith("Payload/") and name.count("/") == 2 and name.endswith(".app/Info.plist"))
        info = plistlib.loads(archive.read(app+"Info.plist"))
        binary_path = app+"Frameworks/qemu-x86_64-softmmu.framework/qemu-x86_64-softmmu"
        data = archive.read(binary_path)
        result = {"artifact": ipa.name, "sha256": actual, "bundleIdentifier": info.get("CFBundleIdentifier"),
                  "version": info.get("CFBundleShortVersionString"), "qemuBinary": macho(data),
                  "embeddingSymbolsPresent": {symbol: (b"_"+symbol.encode()+b"\0") in data for symbol in ["qemu_init", "qemu_main_loop", "qemu_cleanup"]},
                  "vncStringsPresent": b"vnc" in data.lower(), "qemuResourceCount": sum(name.startswith(app+"qemu/") for name in names),
                  "symlinkEntries": [item.filename for item in archive.infolist() if ((item.external_attr>>16)&0o170000)==0o120000],
                  "frameworkBinaries": [], "missingDependencyPaths": [],
                  "verification": "Archive bytes/metadata inspected only. No native load, compilation, execution or boot."}
        for name in names:
            relative = name.removeprefix(app+"Frameworks/")
            pieces = relative.split("/")
            if name.startswith(app+"Frameworks/") and len(pieces) == 2 and pieces[0].endswith(".framework") and pieces[1] == pieces[0][:-len(".framework")]:
                meta = macho(archive.read(name))
                result["frameworkBinaries"].append({"name": relative, **meta})
                for dependency in meta["dependencies"]:
                    if dependency.startswith("@rpath/") and app+"Frameworks/"+dependency[len("@rpath/"):] not in names:
                        result["missingDependencyPaths"].append({"binary":relative, "dependency":dependency})
        return result

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--ipa", type=Path, required=True)
    parser.add_argument("--sha256", required=True)
    parser.add_argument("--report", type=Path, required=True)
    args = parser.parse_args()
    result = inspect(args.ipa, args.sha256)
    args.report.parent.mkdir(parents=True, exist_ok=True)
    args.report.write_text(json.dumps(result, indent=2))
    print(json.dumps({key:result[key] for key in ["bundleIdentifier", "version", "embeddingSymbolsPresent", "qemuResourceCount", "missingDependencyPaths", "verification"]}, indent=2))
