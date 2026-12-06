#!/usr/bin/env python3
"""Make isolated, bytecode-compatible copies of the original RuneBots v2b packages."""
import argparse
import hashlib
from pathlib import Path
import struct
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
UPSTREAM_SHA256 = "b2739682462f6ba43eb7c11f7fb9d51540c85bf0cc260f529c2f5d90db1928d5"
NAMES = {b"RuneBots": b"PaydorRB", b"HOVBots": b"PaydorH"}


def isolate(original, name):
    magic, version = struct.unpack_from("<IH", original)
    if (magic, version) != (0x9E2A83C1, 69):
        raise SystemExit(f"Unexpected Unreal package header in {name}")
    # Equal-width names preserve compact-index tables and absolute resource offsets.
    # This includes the package names serialized into ScriptText and class-name strings.
    updated = original
    for old, new in NAMES.items():
        updated = updated.replace(old, new)
    # Namespaced packages require independent GUIDs for download and client cache lookup.
    guid = hashlib.sha256(b"PaydorBots RuneBots v2b private package " + name).digest()[:16]
    return updated[:36] + guid + updated[52:]


def vendor(archive, output):
    if hashlib.sha256(archive.read_bytes()).hexdigest() != UPSTREAM_SHA256:
        raise SystemExit("Expected the pinned RuneBots v2b archive, rb_v2bfull.zip")
    output.mkdir(parents=True, exist_ok=True)
    with ZipFile(archive) as source:
        for old, new in NAMES.items():
            package = source.read(f"System/{old.decode()}.u")
            (output / (new.decode() + ".u")).write_bytes(isolate(package, new))
        credits = source.read("RB_v2-Readme.txt").splitlines()
        (output.parent / "RuneBots-v2b-Readme.txt").write_bytes(b"\n".join(line.rstrip() for line in credits).rstrip() + b"\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    parser.add_argument("--output", type=Path, default=ROOT / "System")
    args = parser.parse_args()
    vendor(args.archive, args.output)
