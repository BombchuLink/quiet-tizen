#!/usr/bin/env python3
"""Build the Tizen 8 launcher against assemblies pulled from the target TV."""
import argparse
import os
from pathlib import Path
import shutil
import subprocess

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--dotnet", default=os.environ.get("DOTNET", "dotnet"))
    parser.add_argument("--framework", type=Path, default=ROOT / ".local/tv-framework")
    args = parser.parse_args()
    for name in ("Tizen.NUI", "Tizen.Applications.Common", "Tizen.System", "Tizen"):
        if not (args.framework / f"{name}.dll").is_file():
            parser.error(f"Missing {name}.dll; pull it from the TV into {args.framework}")
    jobs = [
        ("Home", HERE / "launcher/src/Home.csproj", [f"-p:TV_FRAMEWORK_DIR={args.framework.resolve()}"]),
        ("QuickLaunch", HERE / "launcher/src/QuickLaunch.csproj", [f"-p:TV_FRAMEWORK_DIR={args.framework.resolve()}"]),
        ("Probe", HERE / "launcher/probe/Probe.csproj", []),
    ]
    for name, project, extra in jobs:
        subprocess.run([
            args.dotnet, "build", str(project), "-c", "Release", "--nologo",
            "-o", str(HERE / ".local/build" / name),
            f"-p:BaseIntermediateOutputPath={HERE / '.local/obj' / name}/",
            "-p:Deterministic=true",
            f"-p:PathMap={HERE}=/_/quiet-tizen/tizen8",
            *extra,
        ], check=True, env={**os.environ, "DOTNET_CLI_TELEMETRY_OPTOUT": "1"})
    package = HERE / ".local/package"
    package.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(HERE / ".local/build/Home/BixbyPromotion.dll", package / "BixbyPromotion.dll")
    shutil.copyfile(HERE / ".local/build/QuickLaunch/QuickLaunch.dll", package / "QuickLaunch.dll")
    shutil.copyfile(HERE / ".local/build/Probe/Probe.dll", package / "Probe.dll")
    assets = package / "quiet-home"
    if assets.exists():
        shutil.rmtree(assets)
    shutil.copytree(HERE / "launcher/assets", assets)
    local_catalog = assets / "apps.local.json"
    if local_catalog.exists():
        shutil.copyfile(local_catalog, assets / "apps.json")
        local_catalog.unlink()
    print("Deployable Tizen 8 files: tizen8/.local/package/")
    print("Review apps.json, source mapping, and device-specific actions before installing.")


if __name__ == "__main__":
    main()