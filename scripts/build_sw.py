"""Populate build/web/sw.js from build/web/precache_manifest.json."""

from __future__ import annotations

import hashlib
import json
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parent.parent
BUILD_WEB = ROOT / "build" / "web"
TEMPLATE_SW = ROOT / "web" / "sw.js"
OUTPUT_SW = BUILD_WEB / "sw.js"
MANIFEST_PATH = BUILD_WEB / "precache_manifest.json"

SHELL_FILES = [
    "./",
    "./index.html",
    "./manifest.json",
    "./favicon.png",
]


def normalize_url(entry: str) -> str | None:
    cleaned = entry.strip().replace("\\", "/")
    if not cleaned:
        return None
    if cleaned.startswith("http://") or cleaned.startswith("https://"):
        return None
    cleaned = cleaned.lstrip("/")
    if cleaned.startswith("./"):
        cleaned = cleaned[2:]
    if cleaned == "sw.js" or cleaned == "precache_manifest.json":
        return None
    return f"./{cleaned}"


def extract_manifest_entries(data: Any) -> list[str]:
    entries: list[str] = []
    if isinstance(data, list):
        for item in data:
            if isinstance(item, str):
                entries.append(item)
            elif isinstance(item, dict):
                for key in ("url", "path", "file", "name"):
                    val = item.get(key)
                    if isinstance(val, str):
                        entries.append(val)
                        break
    elif isinstance(data, dict):
        if "entries" in data and isinstance(data["entries"], list):
            return extract_manifest_entries(data["entries"])
        if "files" in data and isinstance(data["files"], (list, dict)):
            return extract_manifest_entries(data["files"])
        if "assets" in data and isinstance(data["assets"], (list, dict)):
            return extract_manifest_entries(data["assets"])
        for key in data.keys():
            if isinstance(key, str):
                entries.append(key)
    return entries


def collect_precache_urls(manifest_raw: bytes) -> list[str]:
    urls: list[str] = []
    seen: set[str] = set()

    def add(raw: str) -> None:
        normalized = normalize_url(raw) if raw != "./" else "./"
        if normalized is None or normalized in seen:
            return
        seen.add(normalized)
        urls.append(normalized)

    for shell in SHELL_FILES:
        add(shell)

    icons_dir = BUILD_WEB / "icons"
    if icons_dir.is_dir():
        for icon in sorted(icons_dir.iterdir()):
            if icon.is_file():
                add(f"icons/{icon.name}")

    manifest_data = json.loads(manifest_raw.decode("utf-8"))
    for entry in extract_manifest_entries(manifest_data):
        add(entry)

    # Also ensure local canvaskit files exist in the precache list even if omitted
    # or formatted differently in precache_manifest.json.
    canvaskit_dir = BUILD_WEB / "canvaskit"
    if canvaskit_dir.is_dir():
        for file_path in sorted(canvaskit_dir.rglob("*")):
            if file_path.is_file():
                rel = file_path.relative_to(BUILD_WEB).as_posix()
                add(rel)

    return urls


def main() -> None:
    if not MANIFEST_PATH.is_file():
        raise SystemExit(
            f"Missing {MANIFEST_PATH}. Run `flutter build web --release --no-web-resources-cdn --web-content-hash` first."
        )
    if not TEMPLATE_SW.is_file():
        raise SystemExit(f"Missing service worker template: {TEMPLATE_SW}")

    manifest_raw = MANIFEST_PATH.read_bytes()
    precache_urls = collect_precache_urls(manifest_raw)

    # Derive a deterministic cache version hash from the manifest + precache list.
    hasher = hashlib.sha256()
    hasher.update(manifest_raw)
    hasher.update("\n".join(precache_urls).encode("utf-8"))
    cache_version = hasher.hexdigest()[:12]
    cache_name = f"nrm-sola-gratia-{cache_version}"

    template = TEMPLATE_SW.read_text(encoding="utf-8")
    urls_js = json.dumps(precache_urls, indent=2)

    output = template.replace(
        "/*__CACHE_NAME__*/ 'nrm-sola-gratia-dev'",
        json.dumps(cache_name),
    ).replace(
        "/*__PRECACHE_URLS__*/ [\n  './',\n  './index.html',\n  './manifest.json',\n  './favicon.png',\n]",
        urls_js,
    )

    if "/*__CACHE_NAME__*/" in output or "/*__PRECACHE_URLS__*/" in output:
        raise SystemExit("Failed to substitute placeholders in web/sw.js template.")

    OUTPUT_SW.write_text(output, encoding="utf-8")
    print(f"Generated {OUTPUT_SW.relative_to(ROOT)}")
    print(f"  Cache name : {cache_name}")
    print(f"  Precache # : {len(precache_urls)} URLs")


if __name__ == "__main__":
    main()
