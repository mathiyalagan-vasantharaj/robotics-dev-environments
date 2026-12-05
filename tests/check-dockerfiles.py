#!/usr/bin/env python3
"""Static check: every environment folder is a self-contained build context (each COPY source exists in the
Dockerfile's own folder)."""
import pathlib
import sys

root = pathlib.Path(__file__).resolve().parent.parent
bad = 0
for df in sorted(root.glob("**/Dockerfile")):
    for n, line in enumerate(df.read_text().splitlines(), 1):
        parts = line.split()
        if parts[:1] == ["COPY"] and not any(p.startswith("--from") for p in parts):
            for src in [p for p in parts[1:-1] if not p.startswith("--")]:
                if not (df.parent / src).exists():
                    print(f"{df.relative_to(root)}:{n}: COPY source missing in {df.parent.name}/: {src}")
                    bad = 1
print("Dockerfile COPY sources: " + ("FAIL" if bad else "ok"))
sys.exit(bad)
