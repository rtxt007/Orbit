#!/usr/bin/env python3
"""Produce a concrete XcodeGen specification. Never enable a runtime by pretending it exists."""
import argparse
from pathlib import Path
import yaml

def configure(root, profile):
    spec = yaml.safe_load((root / "project.yml").read_text())
    if profile in ("open-model", "computer"):
        spec["packages"]["OrbitMLX"] = {"path": "Integrations/MLX"}
        spec["targets"]["Orbit"]["dependencies"].append({"package": "OrbitMLX", "product": "OrbitMLX"})
    if profile == "computer":
        frameworks = sorted((root / "Runtime/Frameworks").glob("*.framework"))
        if not frameworks or not (root / "Runtime/GuestBoot/vmlinuz-virt").is_file():
            raise ValueError("Stage a verified interpreter-only UTM runtime and guest boot data first")
        for path in frameworks:
            spec["targets"]["Orbit"]["dependencies"].append({"framework": path.relative_to(root).as_posix(), "embed": True, "link": False, "codeSign": True})
        for path in ["Runtime/qemu", "Runtime/GuestBoot", "Runtime/UpstreamNotices", "Runtime/runtime-provenance.json"]:
            spec["targets"]["Orbit"]["sources"].append({"path": path, "type": "folder" if (root/path).is_dir() else "file", "buildPhase": "resources"})
    destination = root / "project.generated.yml"
    destination.write_text(yaml.safe_dump(spec, sort_keys=False))
    return destination

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--profile", choices=["foundation", "open-model", "computer"], default="foundation")
    args = parser.parse_args()
    print(configure(Path(__file__).resolve().parents[1], args.profile))
