#!/usr/bin/env python3
"""Build and verify publish/ - exactly what the ModelScope studio repo root must contain.

    python3 tools/make_publish.py              # assemble from the newest exports/v*/web/
    python3 tools/make_publish.py --check      # verify only, write nothing
    python3 tools/make_publish.py --from exports/v1.9/web

The folder is the upload: pick its contents in the web UI, or `cp -R publish/. <studio repo>/`.
Static studios serve the root file named index.html, so "opens on the newest build" means this
folder's index.html replaced the old one - the filename never changes, only its content.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import re
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PUB = ROOT / "publish"
ARCHIVE = "v05_demo.html"  # the repo-root index.html is the v05 prototype, kept for the record
MANIFEST = "SHA256SUMS.txt"
AUTHORED = ("README.md", ".gitattributes")  # hand-written, must already be in publish/
DOTFILES = (".gdignore",)  # keeps the Godot importer out of the Web export PNGs


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for block in iter(lambda: handle.read(1 << 20), b""):
            digest.update(block)
    return digest.hexdigest()


def game_version() -> str:
    text = (ROOT / "scripts" / "core" / "GameManager.gd").read_text(encoding="utf-8")
    match = re.search(r'const GAME_VERSION := "([^"]+)"', text)
    if match is None:
        raise SystemExit("cannot read GAME_VERSION from scripts/core/GameManager.gd")
    return match.group(1)


def version_key(tag: str) -> tuple[int, ...]:
    return tuple(int(part) for part in tag.lstrip("v").split("."))


def web_dir_from_args(raw: str | None) -> Path:
    if raw is None:
        candidates = sorted(
            (p.parent for p in (ROOT / "exports").glob("v*/web/index.html")),
            key=lambda p: version_key(p.parent.name),
        )
        if not candidates:
            raise SystemExit("no exports/v*/web/index.html found - export the Web preset first")
        return candidates[-1]
    path = (ROOT / raw).resolve() if not Path(raw).is_absolute() else Path(raw)
    if not (path / "index.html").is_file():
        raise SystemExit(f"{path.relative_to(ROOT) if path.is_relative_to(ROOT) else path} has no index.html")
    return path


def godot_config(entry: Path) -> dict:
    text = entry.read_text(encoding="utf-8")
    if "GODOT_CONFIG" not in text:
        raise SystemExit(f"{entry.name} has no GODOT_CONFIG - this is not a Godot Web entry page")
    match = re.search(r"const GODOT_CONFIG = (\{.*?\});", text, re.DOTALL)
    if match is None:
        raise SystemExit(f"cannot parse GODOT_CONFIG out of {entry}")
    return json.loads(match.group(1))


def expected_names(config: dict) -> list[str]:
    """The 9 Web export files, from the entry page's own declaration."""
    prefix = config["executable"]
    sizes = config["fileSizes"]
    names = [f"{prefix}.html", f"{prefix}.js", f"{prefix}.wasm", f"{prefix}.pck", f"{prefix}.png",
             f"{prefix}.icon.png", f"{prefix}.apple-touch-icon.png",
             f"{prefix}.audio.worklet.js", f"{prefix}.audio.position.worklet.js"]
    for name in (f"{prefix}.wasm", f"{prefix}.pck"):
        if name not in sizes:
            raise SystemExit(f"GODOT_CONFIG.fileSizes does not list {name}")
    return names


def load_manifest() -> dict[str, str]:
    path = PUB / MANIFEST
    if not path.is_file():
        return {}
    table: dict[str, str] = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        parts = line.split("  ")
        if len(parts) == 2:
            table[parts[1]] = parts[0]
    return table


def check(sources: Path, problems: list[str]) -> list[str]:
    names = expected_names(godot_config(sources / "index.html"))
    config = godot_config(sources / "index.html")
    tag = sources.parent.name

    if tag.lstrip("v") != game_version():
        problems.append(f"{sources.relative_to(ROOT)} is build {tag} but GAME_VERSION is {game_version()}")
    for name in names:
        if not (sources / name).is_file():
            problems.append(f"source export is missing {name}")

    if not PUB.is_dir():
        problems.append(f"{PUB.relative_to(ROOT)}/ does not exist - run without --check first")
        return names
    checksummed = set(names) | {ARCHIVE, *AUTHORED}
    for name in sorted(checksummed):
        if not (PUB / name).is_file():
            problems.append(f"publish/{name} is missing")
    if not (PUB / ".gdignore").is_file():
        problems.append("publish/.gdignore is missing - the Godot importer will pack the export PNGs into every pck")
    for stray in PUB.rglob("*.import"):
        problems.append(f"publish/{stray.name} means something was imported despite .gdignore")

    manifest = load_manifest()
    if not manifest:
        problems.append(f"publish/{MANIFEST} is missing - run without --check to rewrite it")
    allowed = checksummed | {MANIFEST, *DOTFILES}
    for entry in sorted(PUB.iterdir()):
        if entry.name not in allowed or not entry.is_file():
            problems.append(f"publish/{entry.name} is not an allowed upload file")
    for extra in sorted(set(manifest) - checksummed):
        problems.append(f"{MANIFEST} includes unexpected file {extra}")
    for name in sorted(checksummed):
        if (PUB / name).is_file() and manifest.get(name) != sha256(PUB / name):
            problems.append(f"publish/{name} does not match {MANIFEST}")
    for name in sorted(names):
        size = (PUB / name).stat().st_size if (PUB / name).is_file() else -1
        declared = config["fileSizes"].get(name)
        if declared is not None and size != declared:
            problems.append(f"publish/{name} is {size} bytes, GODOT_CONFIG declares {declared}")
        if (PUB / name).is_file() and sources.is_dir() and (sources / name).is_file() \
                and (PUB / name).read_bytes() != (sources / name).read_bytes():
            problems.append(f"publish/{name} differs from {sources.relative_to(ROOT)}/{name} - rebuild it")
    if (PUB / "index.html").is_file() and (PUB / ARCHIVE).is_file():
        root_proto = (ROOT / "index.html").read_bytes()
        if (PUB / ARCHIVE).read_bytes() != root_proto:
            problems.append(f"publish/{ARCHIVE} differs from the repo-root v05 prototype")
    return names


def build(sources: Path) -> int:
    config = godot_config(sources / "index.html")
    names = expected_names(config)
    PUB.mkdir(exist_ok=True)
    for name in names:
        shutil.copy2(sources / name, PUB / name)
    shutil.copy2(ROOT / "index.html", PUB / ARCHIVE)
    for name in AUTHORED:
        if not (PUB / name).is_file():
            print(f"FAIL publish/{name} is missing - it is hand-written, restore it from git")
            return 1
    (PUB / ".gdignore").touch(exist_ok=True)

    lines = []
    for name in (*names, ARCHIVE, *AUTHORED):
        lines.append(f"{sha256(PUB / name)}  {name}")
    (PUB / MANIFEST).write_text("\n".join(lines) + "\n", encoding="utf-8")

    total = sum((PUB / name).stat().st_size for name in names)
    print(f"source   {sources.relative_to(ROOT)}  (GAME_VERSION {game_version()})")
    for name in (*names, ARCHIVE, *AUTHORED):
        print(f"  {name:<32} {(PUB / name).stat().st_size:>11,}  {sha256(PUB / name)[:12]}")
    print(f"engine   {total:,} bytes across {len(names)} files")
    return 0


def report(kind: str, sources: Path, names: list[str], problems: list[str]) -> int:
    print(f"{kind:<9} {PUB.relative_to(ROOT)}/ against {sources.relative_to(ROOT)}")
    print(f"files     {len(names)} export + {len(AUTHORED)} authored + {len(DOTFILES)} dotfile + {MANIFEST}")
    for problem in problems:
        print(f"  - {problem}")
    print(f"RESULT {'PASS' if not problems else 'FAIL'}")
    return 0 if not problems else 1


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--check", action="store_true", help="verify publish/ without writing")
    parser.add_argument("--from", dest="src", help="Web export directory, default: newest exports/v*/web")
    args = parser.parse_args()

    sources = web_dir_from_args(args.src)
    problems: list[str] = []
    names = check(sources, problems)
    if args.check:
        return report("check", sources, names, problems)
    if build(sources):
        return 1
    problems = []
    names = check(sources, problems)
    return report("verify", sources, names, problems)


if __name__ == "__main__":
    sys.exit(main())
