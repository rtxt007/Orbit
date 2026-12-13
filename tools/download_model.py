#!/usr/bin/env python3
"""Download public MLX weights on the user's computer, pinned to an exact revision.
No API token is read or logged. This command is opt-in and is not run by CI.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import urllib.parse
import urllib.request

def fetch_json(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "Orbit-feasibility-prototype"}), timeout=60) as response:
        return json.load(response)

def download(repository, revision, accepted_license, output, max_bytes):
    if not re.fullmatch(r"[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+", repository) or not re.fullmatch(r"[0-9a-f]{40}", revision):
        raise ValueError("Use a public namespace/repository and exact 40-character commit revision")
    if output.exists():
        raise ValueError("Choose a new output folder; existing model data is never overwritten")
    metadata = fetch_json(f"https://huggingface.co/api/models/{repository}/revision/{revision}?blobs=true")
    if metadata.get("sha") != revision:
        raise ValueError("Repository did not resolve to the requested revision")
    license_id = metadata.get("cardData", {}).get("license")
    if not isinstance(license_id, str) or license_id != accepted_license:
        raise ValueError(f"Review the model card/license first. Declared license is {license_id!r}")
    files = []
    for item in metadata.get("siblings", []):
        name = item["rfilename"]
        if "/" in name or "\\" in name or name in (".", "..", "orbit-model.json"):
            continue
        if name.endswith((".safetensors", ".json", ".jinja", ".model")) or name in ("README.md", "LICENSE", "LICENSE.txt", "vocab.txt", "merges.txt"):
            files.append(item)
    if not any(item["rfilename"].endswith(".safetensors") for item in files):
        raise ValueError("No local safetensors weights found")
    declared_size = sum(item.get("size", item.get("lfs", {}).get("size", 0)) for item in files)
    if declared_size > max_bytes:
        raise ValueError("Model exceeds the requested download budget")
    output.mkdir(parents=True)
    hashes, actual_total = {}, 0
    for item in files:
        name = item["rfilename"]
        print("Downloading", name, flush=True)
        url = f"https://huggingface.co/{repository}/resolve/{revision}/{urllib.parse.quote(name)}"
        temporary = output / (name + ".part")
        hasher = hashlib.sha256()
        with urllib.request.urlopen(url, timeout=120) as response, temporary.open("xb") as file:
            while block := response.read(1024*1024):
                actual_total += len(block)
                if actual_total > max_bytes:
                    raise ValueError("Download exceeded its byte budget; incomplete folder was left for inspection")
                hasher.update(block)
                file.write(block)
        checksum = hasher.hexdigest()
        expected = item.get("lfs", {}).get("sha256")
        if expected and checksum != expected:
            raise ValueError("Upstream LFS checksum mismatch: " + name)
        temporary.rename(output/name)
        hashes[name] = checksum
    manifest = {"repository": repository, "revision": revision, "license": license_id, "files": hashes}
    (output/"orbit-model.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    print("Complete. Copy this folder's contents into the app's Orbit/Models/current directory.")

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--repository", required=True)
    parser.add_argument("--revision", required=True)
    parser.add_argument("--accept-license", required=True, help="Model-card license identifier after you have reviewed its terms")
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--max-gib", type=float, default=6)
    args = parser.parse_args()
    download(args.repository, args.revision, args.accept_license, args.output, int(args.max_gib*1024**3))
