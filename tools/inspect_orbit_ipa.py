#!/usr/bin/env python3
"""Validate an actual Orbit device archive without claiming installation or execution."""
import argparse
import hashlib
import json
from pathlib import Path
import plistlib
import zipfile

from inspect_runtime import macho


def inspect(ipa, profile):
    with ipa.open("rb") as stream:
        checksum = hashlib.file_digest(stream, "sha256").hexdigest()
    with zipfile.ZipFile(ipa) as archive:
        names = set(archive.namelist())
        app = "Payload/Orbit.app/"
        info = plistlib.loads(archive.read(app + "Info.plist"))
        executable = app + info["CFBundleExecutable"]
        main = macho(archive.read(executable))
        frameworks = []
        missing = []
        for name in sorted(names):
            relative = name.removeprefix(app + "Frameworks/")
            pieces = relative.split("/")
            if name.startswith(app + "Frameworks/") and len(pieces) == 2 and pieces[0].endswith(".framework") and pieces[1] == pieces[0][:-10]:
                metadata = macho(archive.read(name))
                frameworks.append({"name": relative, **metadata})
        for binary in [{"name": "Orbit", **main}, *frameworks]:
            for dependency in binary["dependencies"]:
                if dependency.startswith("@rpath/") and app + "Frameworks/" + dependency[7:] not in names:
                    missing.append({"binary": binary["name"], "dependency": dependency})
        boot = {name: app + "GuestBoot/" + name in names for name in ["vmlinuz-virt", "initramfs-virt"]}
        checks = {
            "bundleIdentifier": info.get("CFBundleIdentifier") == "org.orbitlab.local",
            "deviceExecutable": main["arm64"] and main["iOSDevice"],
            "deviceFrameworks": all(item["arm64"] and item["iOSDevice"] for item in frameworks),
            "bundledDependencyPaths": not missing,
        }
        if profile == "computer":
            checks.update(guestBootData=all(boot.values()),
                          embeddedQEMU=app + "Frameworks/qemu-x86_64-softmmu.framework/qemu-x86_64-softmmu" in names,
                          runtimeProvenance=app + "runtime-provenance.json" in names,
                          upstreamNotices=any(name.startswith(app + "UpstreamNotices/") for name in names))
        return {"kind": "Archive inspection only; no signing, installation, dynamic loading, boot or inference",
                "profile": profile, "artifact": ipa.name, "bytes": ipa.stat().st_size,
                "sha256": checksum,
                "minimumOS": info.get("MinimumOSVersion"), "bundleIdentifier": info.get("CFBundleIdentifier"),
                "mainExecutable": main, "frameworks": frameworks, "frameworkCount": len(frameworks),
                "guestBootData": boot, "metalLibraries": sorted(name for name in names if name.endswith(".metallib")),
                "missingDependencyPaths": missing, "checks": checks, "allChecksPassed": all(checks.values())}


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--ipa", type=Path, required=True)
    parser.add_argument("--profile", choices=["foundation", "open-model", "computer"], required=True)
    parser.add_argument("--report", type=Path, required=True)
    args = parser.parse_args()
    result = inspect(args.ipa, args.profile)
    args.report.parent.mkdir(parents=True, exist_ok=True)
    args.report.write_text(json.dumps(result, indent=2), encoding="utf-8")
    print(json.dumps({key: result[key] for key in ["artifact", "bytes", "sha256", "frameworkCount", "checks", "allChecksPassed"]}, indent=2))
    raise SystemExit(0 if result["allChecksPassed"] else 1)
