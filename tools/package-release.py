#!/usr/bin/env python3
import argparse
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile

ROOT = Path(__file__).resolve().parents[1]
PACKAGES = ("System/PaydorBots.u", "System/PaydorRB.u", "System/PaydorH.u")
FILES = PACKAGES + ("System/PaydorBots.int", "README.md", "RuneBots-v2b-Readme.txt")


def package(output):
    for name in PACKAGES:
        with (ROOT / name).open("rb") as binary:
            if binary.read(4) != bytes.fromhex("c1832a9e"):
                raise SystemExit(f"Invalid Unreal package: {name}")
    output.parent.mkdir(parents=True, exist_ok=True)
    with ZipFile(output, "w", ZIP_DEFLATED) as archive:
        for name in FILES:
            archive.write(ROOT / name, name)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Package a compiled PaydorBots release.")
    parser.add_argument("output", type=Path)
    package(parser.parse_args().output)
