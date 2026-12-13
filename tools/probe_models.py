#!/usr/bin/env python3
"""Record public immutable model metadata, never weights, credentials or inference."""
import argparse
from datetime import datetime, timezone
import json
from pathlib import Path
import urllib.request


def probe(repository):
    result = {"repository": repository, "phoneBenchmarks": None}
    try:
        request = urllib.request.Request("https://huggingface.co/api/models/" + repository + "?blobs=true",
                                         headers={"User-Agent": "Orbit-feasibility-prototype"})
        with urllib.request.urlopen(request, timeout=20) as response:
            data = json.load(response)
        revision = data.get("sha", "")
        if len(revision) != 40 or any(c not in "0123456789abcdef" for c in revision):
            raise ValueError("Model endpoint did not return an immutable revision")
        result.update(revision=revision, license=data.get("cardData", {}).get("license"),
                      files=[{"name": item["rfilename"],
                              "size": item.get("size", item.get("lfs", {}).get("size")),
                              "sha256": item.get("lfs", {}).get("sha256")}
                             for item in data.get("siblings", [])])
    except Exception as error:
        result["error"] = str(error)
    return result


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    source = Path(__file__).resolve().parents[1] / "Benchmarks/models.json"
    candidates = json.loads(source.read_text())["candidates"]
    result = {"kind": "Public metadata only; no weights, inference or hardware benchmark",
              "observedUTC": datetime.now(timezone.utc).isoformat(),
              "candidates": [probe(item["repository"]) for item in candidates]}
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(result, indent=2), encoding="utf-8")
    print("Recorded", len(candidates), "candidate metadata results; inspect each entry for errors.")
