"""Packs the small map tiles and flags of a finished web build for offline use.

„Nauka offline” would otherwise ask for over 4500 files one by one, which
GitHub Pages limits (429). web/offline.js cuts the packs back into files.

    python tools/build_offline_packs.py build/web [--check]
"""

import hashlib
import json
import shutil
import sys
from pathlib import Path

KINDS = ("assets/assets/maps/styles/relief/tiles/", "assets/assets/flags/")
PACK_BYTES = 4_000_000


def packs(web: Path):
    entries = json.loads((web / "precache_manifest.json").read_text("utf-8"))["entries"]
    for kind in KINDS:
        files, size = [], 0
        for entry in sorted((e for e in entries if e["url"].startswith(kind)), key=lambda e: e["url"]):
            files.append([entry["url"], entry["size"]])
            size += entry["size"]
            if size >= PACK_BYTES:
                yield files
                files, size = [], 0
        if files:
            yield files


def build(web: Path):
    out = web / "offline"
    shutil.rmtree(out, ignore_errors=True)
    out.mkdir()
    index = []
    for files in packs(web):
        data = b"".join((web / url).read_bytes() for url, _ in files)
        assert len(data) == sum(size for _, size in files), "size differs from precache_manifest.json"
        url = f"offline/pack.{hashlib.sha256(data).hexdigest()[:8]}.bin"
        (web / url).write_bytes(data)
        index.append({"url": url, "size": len(data), "files": files})
    (out / "index.json").write_text(json.dumps({"packs": index}, separators=(",", ":")), "utf-8")
    print(f"{len(index)} packs, {sum(len(p['files']) for p in index)} files, {sum(p['size'] for p in index) / 1e6:.1f} MB")


def check(web: Path):
    index = json.loads((web / "offline/index.json").read_text("utf-8"))["packs"]
    assert index, "no packs"
    for pack in index:
        data = (web / pack["url"]).read_bytes()
        assert len(data) == pack["size"], pack["url"]
        offset = 0
        for url, size in pack["files"]:
            assert data[offset : offset + size] == (web / url).read_bytes(), url
            offset += size
        assert offset == len(data), pack["url"]
    print("offline packs OK")


if __name__ == "__main__":
    folder = Path(sys.argv[1])
    check(folder) if "--check" in sys.argv else build(folder)
