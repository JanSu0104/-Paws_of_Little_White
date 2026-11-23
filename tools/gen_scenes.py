#!/usr/bin/env python3
"""Regenerate every gameplay .tscn from scenes/act1/template_scene.tscn.

Each scene file differs from the template in exactly two places: its `scene_id`
export and its `uid`. Existing uids are preserved so references stay stable;
new scenes get a uid derived from their path (deterministic, never random).

Usage:  python3 tools/gen_scenes.py [--check]
  --check  report drift instead of writing
"""

import hashlib
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
TEMPLATE = ROOT / "scenes/act1/template_scene.tscn"
DATA_DIR = ROOT / "data/scenes"
SCENES_DIR = ROOT / "scenes"

UID_RE = re.compile(r'^\[gd_scene (.*)uid="(uid://[^"]+)"(.*)\]$', re.M)
SCENE_ID_RE = re.compile(r'^scene_id = .*$', re.M)


def scene_ids():
    for act_dir in sorted(DATA_DIR.iterdir()):
        if not (act_dir.is_dir() and act_dir.name.startswith("act")):
            continue
        for json_path in sorted(act_dir.glob("*.json")):
            data = json.loads(json_path.read_text(encoding="utf-8"))
            scene_id = data.get("id") or json_path.stem
            yield scene_id, act_dir.name, json_path


def uid_for(scene_id: str, act: str) -> str:
    rel = f"scenes/{act}/{scene_id}.tscn"
    return "uid://" + hashlib.md5(rel.encode("utf-8")).hexdigest()[:12]


def existing_uid(path: pathlib.Path):
    if not path.exists():
        return None
    match = UID_RE.search(path.read_text(encoding="utf-8"))
    return match.group(2) if match else None


def build(template: str, scene_id: str, uid: str) -> str:
    out = SCENE_ID_RE.sub(f'scene_id = "{scene_id}"', template, count=1)
    out = UID_RE.sub(lambda m: f'[gd_scene {m.group(1)}uid="{uid}"{m.group(3)}]', out, count=1)
    return out


def main():
    check_only = "--check" in sys.argv
    template = TEMPLATE.read_text(encoding="utf-8")
    if 'scene_id = "PLACEHOLDER"' not in template:
        sys.exit("template_scene.tscn must keep scene_id = \"PLACEHOLDER\"")

    seen_uids, written, drift, expected = {}, [], [], set()

    for scene_id, act, json_path in scene_ids():
        target = SCENES_DIR / act / f"{scene_id}.tscn"
        uid = existing_uid(target) or uid_for(scene_id, act)
        if uid in seen_uids:
            sys.exit(f"uid collision between {seen_uids[uid]} and {target}")
        seen_uids[uid] = target
        expected.add(str(target))

        content = build(template, scene_id, uid)
        if check_only:
            if not target.exists() or target.read_text(encoding="utf-8") != content:
                drift.append(target.relative_to(ROOT))
        elif not target.exists() or target.read_text(encoding="utf-8") != content:
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text(content, encoding="utf-8")
            written.append(target.relative_to(ROOT))

    orphans = [
        p.relative_to(ROOT)
        for p in SCENES_DIR.glob("act*/s*_*.tscn")
        if str(p) not in expected
    ]

    if check_only:
        print(f"drift: {len(drift)} file(s) differ from template")
        for path in drift:
            print("  need regen:", path)
    else:
        print(f"regenerated: {len(written)} file(s)")
        for path in written:
            print("  wrote:", path)
    for path in orphans:
        print("  WARNING orphan scene (no matching json):", path)
    return 1 if (check_only and drift) or orphans else 0


if __name__ == "__main__":
    sys.exit(main())
