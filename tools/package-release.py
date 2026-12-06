#!/usr/bin/env python3
import argparse
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile

ROOT = Path(__file__).resolve().parents[1]
FILES = ("System/PaydorBots.u", "System/PaydorBots.int", "README.md", "Install-RuneBots-Dependency.ps1")


def package(output):
    package_file = ROOT / FILES[0]
    with package_file.open("rb") as binary:
        if binary.read(4) != bytes.fromhex("c1832a9e"):
            raise SystemExit("Build System/PaydorBots.u with Rune's UCC compiler first.")
    output.parent.mkdir(parents=True, exist_ok=True)
    with ZipFile(output, "w", ZIP_DEFLATED) as archive:
        for name in FILES:
            archive.write(ROOT / name, name)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Package a compiled PaydorBots release.")
    parser.add_argument("output", type=Path)
    package(parser.parse_args().output)
