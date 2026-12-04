#!/usr/bin/env python3
"""Static check: every COPY source in every Dockerfile exists relative to the repository root (the build context)."""
import pathlib
import sys

root = pathlib.Path(__file__).resolve().parent.parent
bad = 0
for df in sorted(root.glob("**/Dockerfile")):
    if "/humble/ros_" in str(df):  # legacy Dockerfiles keep their own context
        continue
    for n, line in enumerate(df.read_text().splitlines(), 1):
        parts = line.split()
        if parts[:1] == ["COPY"] and not any(p.startswith("--from") for p in parts):
            for src in [p for p in parts[1:-1] if not p.startswith("--")]:
                if not (root / src).exists():
                    print(f"{df.relative_to(root)}:{n}: COPY source missing: {src}")
                    bad = 1
print("Dockerfile COPY sources: " + ("FAIL" if bad else "ok"))
sys.exit(bad)
