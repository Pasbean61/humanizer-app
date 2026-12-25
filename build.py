#!/usr/bin/env python3
"""Put web/index.src.html and the files in skills/ together into one page, dist/index.html.

Every skill file is checked against the git blob hash recorded in skills/manifest.json, so a
build fails if a bundled skill no longer matches the upstream commit it claims to come from.
Changed a skill on purpose? Run `python3 build.py --allow-modified`.
"""
import hashlib
import json
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent
PLACEHOLDER = "__SKILLS_JSON__"


def blob_sha(data: bytes) -> str:
    return hashlib.sha1(b"blob %d\0" % len(data) + data).hexdigest()


def main() -> int:
    allow_modified = "--allow-modified" in sys.argv[1:]
    manifest = json.loads((ROOT / "skills/manifest.json").read_text(encoding="utf-8"))
    modified = []
    for skill in manifest["skills"]:
        files = {}
        for name in skill["files"]:
            data = (ROOT / "skills" / skill["id"] / name).read_bytes()
            sha = blob_sha(data)
            if sha != skill["sha"][name]:
                modified.append(f"{skill['id']}/{name}")
            files[name] = data.decode("utf-8")
        skill["files"] = files
    if modified:
        print("differs from the recorded upstream version:", *modified, sep="\n  ")
        if not allow_modified:
            return 1

    page = (ROOT / "web/index.src.html").read_text(encoding="utf-8")
    if page.count(PLACEHOLDER) != 1:
        print(f"web/index.src.html must contain {PLACEHOLDER} exactly once")
        return 1
    # "<" is escaped so that no skill text can close the <script> element it sits in
    data = json.dumps(manifest, ensure_ascii=False).replace("<", "\\u003c")
    out = ROOT / "dist/index.html"
    out.parent.mkdir(exist_ok=True)
    out.write_bytes(page.replace(PLACEHOLDER, data).encode("utf-8"))
    print(f"built {out.relative_to(ROOT)} ({out.stat().st_size // 1024} KB, {len(manifest['skills'])} skills)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
