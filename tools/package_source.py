#!/usr/bin/env python3
"""Create the reviewable source archive, including hidden CI workflows, without binaries/data."""
import argparse
import hashlib
from pathlib import Path
import zipfile

EXCLUDED = {".git", ".build", "build", "__pycache__", ".swiftpm", "DerivedData"}


def package(root, destination):
    if root == destination or root in destination.parents:
        raise ValueError("Archive destination must be outside the source directory")
    files = [path for path in root.rglob("*") if path.is_file()
             and path.relative_to(root).parts[0] != "Runtime"
             and not any(part in EXCLUDED for part in path.relative_to(root).parts)
             and path.name != "project.generated.yml"
             and path.suffix not in {".pyc", ".safetensors", ".ipa", ".img", ".gz", ".part"}]
    destination.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(destination, "w", zipfile.ZIP_DEFLATED) as archive:
        for path in sorted(files):
            archive.write(path, Path("Orbit") / path.relative_to(root))
    checksum = hashlib.sha256(destination.read_bytes()).hexdigest()
    destination.with_suffix(destination.suffix+".sha256").write_text(checksum+"  "+destination.name+"\n")
    print(f"Saved {len(files)} source/evidence files: {destination} ({destination.stat().st_size} bytes)")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    package(Path(__file__).resolve().parents[1], args.output.resolve())
