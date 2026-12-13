#!/usr/bin/env python3
"""Portable structural validation. This is explicitly not a Swift compiler or native test."""
import json
from pathlib import Path
import plistlib
import re
import yaml

ROOT = Path(__file__).resolve().parents[1]

def luminance(hex_value):
    channels = [int(hex_value[i:i+2],16)/255 for i in (0,2,4)]
    linear = [v/12.92 if v <= 0.04045 else ((v+0.055)/1.055)**2.4 for v in channels]
    return sum(v*w for v,w in zip(linear,(0.2126,0.7152,0.0722)))

def contrast(a,b):
    values=sorted([luminance(a),luminance(b)])
    return round((values[1]+.05)/(values[0]+.05),3)

def main():
    counts={"json":0,"yaml":0,"plist":0,"python":0,"localMarkdownLinks":0}
    for path in ROOT.rglob("*"):
        if path.relative_to(ROOT).parts[0] == "Runtime" or any(part in {".build","build","__pycache__"} for part in path.relative_to(ROOT).parts) or not path.is_file():
            continue
        if path.suffix == ".json": json.loads(path.read_text(encoding="utf-8"));counts["json"]+=1
        elif path.suffix in (".yml",".yaml"): yaml.load(path.read_text(),Loader=yaml.BaseLoader);counts["yaml"]+=1
        elif path.suffix == ".plist": plistlib.loads(path.read_bytes());counts["plist"]+=1
        elif path.suffix == ".py": compile(path.read_text(encoding="utf-8"),str(path),"exec");counts["python"]+=1
        elif path.suffix == ".md":
            for target in re.findall(r"\]\(([^)]+)\)",path.read_text(encoding="utf-8")):
                if "://" not in target and not target.startswith("#"):
                    local=(path.parent/target.split("#")[0]).resolve()
                    if not local.exists(): raise ValueError(f"Broken local Markdown link in {path.name}: {target}")
                    counts["localMarkdownLinks"]+=1
    colors={
        "lightInkOnPage":contrast("202721","f5f2ea"),
        "lightSecondaryOnPage":contrast("60685e","f5f2ea"),
        "lightSecondaryOnSurface":contrast("60685e","fffdf8"),
        "whiteOnActionFillBothThemes":contrast("ffffff","b83918"),
        "darkInkOnPage":contrast("f2f2e7","111610"),
        "darkSecondaryOnPage":contrast("b5bdac","111610"),
        "darkAccentOnPage":contrast("ff916b","111610")}
    assert all(value >= 4.5 for value in colors.values())
    for name in ("Page","Surface","Ink","Secondary","Line","AccentColor","ActionFill"):
        assert (ROOT/f"App/Assets.xcassets/{name}.colorset/Contents.json").is_file()
    assert (ROOT/"App/Assets.xcassets/AppIcon.appiconset/AppIcon.png").is_file()
    core = json.loads((ROOT/"Docs/CORE-TESTS.json").read_text()) if (ROOT/"Docs/CORE-TESTS.json").exists() else None
    result={"kind":"Portable structural checks; not Apple SDK compilation", "counts":counts,"declaredTokenContrast":colors,
            "sharedCoreEvidence": {"executedTests":core["executedXCTestCount"],"exitCode":core["exitCode"],"environment":core["environment"]} if core else None,
            "appleSDKCompilationPerformedByThisCheck":False,"modelExecuted":False,"phoneTested":False}
    print(json.dumps(result,indent=2))
    return result

if __name__ == "__main__": main()
