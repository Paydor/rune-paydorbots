#!/usr/bin/env python3
"""Build the PaydorBots package with an installed copy of Rune Gold."""
import argparse
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
MOD_PACKAGES = ("PaydorRB", "PaydorH", "PaydorBots")
PACKAGES = ("Arena", "HeadBall", "JunModel", "HallsOfValhalla", *MOD_PACKAGES)
RESOURCE_DIRS = ("Textures", "Sounds", "Meshes", "Music")


def link_or_copy(source, destination):
    try:
        os.link(source, destination)
    except OSError:
        shutil.copy2(source, destination)


def build(game, output, launcher):
    system = game / "System"
    for filename in ("UCC.exe", "Arena.u", "HeadBall.u", "JunModel.u", "HallsOfValhalla.u"):
        if not (system / filename).is_file():
            raise SystemExit(f"Missing {system / filename}. Install Rune Gold.")
    ini = system / "RuneGoldRemastered" / "backup" / "Default.ini"
    if not ini.is_file():
        ini = system / "Default.ini"
    original = ini.read_text(encoding="latin-1").splitlines()
    included = {f"editpackages={package.casefold()}" for package in PACKAGES}
    settings = [line for line in original if line.casefold().strip() not in included]
    index = max(index for index, line in enumerate(settings) if line.startswith("EditPackages="))
    settings[index + 1:index + 1] = [f"EditPackages={package}" for package in PACKAGES]

    with tempfile.TemporaryDirectory(prefix="paydorbots-build-") as work:
        staging = Path(work)
        build_system = staging / "System"
        build_system.mkdir()
        for asset in system.iterdir():
            if asset.is_file() and (asset.suffix.lower() in (".dll", ".u", ".int") or asset.name == "UCC.exe"):
                if asset.name.lower() not in ("paydorbots.u", "paydorbots.int", "paydorrb.u", "paydorh.u") and not asset.is_symlink():
                    link_or_copy(asset, build_system / asset.name)
        for directory in RESOURCE_DIRS:
            if (game / directory).is_dir():
                shutil.copytree(game / directory, staging / directory, copy_function=link_or_copy)
        for package in MOD_PACKAGES:
            shutil.copytree(ROOT / package, staging / package)
        shutil.copyfile(ini.with_name("DefUser.ini"), build_system / "User.ini")
        (build_system / "MakePaydorBots.ini").write_bytes(("\r\n".join(settings) + "\r\n").encode("latin-1"))
        executable = "UCC.exe" if launcher else str(build_system / "UCC.exe")
        subprocess.run(launcher + [executable, "make", "ini=MakePaydorBots.ini"], cwd=build_system, check=True, timeout=120)
        output.parent.mkdir(parents=True, exist_ok=True)
        for package in MOD_PACKAGES[:-1]:
            shutil.copyfile(build_system / f"{package}.u", output.parent / f"{package}.u")
        shutil.copyfile(build_system / "PaydorBots.u", output)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("game", type=Path, help="Rune Gold installation directory")
    parser.add_argument("--launcher", action="append", default=[], help="Optional UCC launcher, for example wine")
    parser.add_argument("--output", type=Path, default=ROOT / "System" / "PaydorBots.u")
    args = parser.parse_args()
    build(args.game.resolve(), args.output.resolve(), args.launcher)
