#!/usr/bin/env python3
"""Validate Moodtone store metadata limits, keyword rules, and asset specs."""

from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image

REPO_ROOT = Path(__file__).resolve().parents[2]
STORE_DIR = REPO_ROOT / "store"

PLAY_LIMITS: dict[str, int] = {
    "title.txt": 30,
    "short_description.txt": 80,
    "full_description.txt": 4000,
    "changelogs/1.txt": 500,
}

ASC_LIMITS: dict[str, int] = {
    "name.txt": 30,
    "subtitle.txt": 30,
    "promotional_text.txt": 170,
    "description.txt": 4000,
    "keywords.txt": 100,
    "release_notes.txt": 4000,
}

REQUIRED_ASSETS: list[tuple[str, int, int]] = [
    ("google-play/assets/icon-512x512.png", 512, 512),
    ("google-play/assets/feature-graphic-1024x500.png", 1024, 500),
    ("apple-app-store/assets/app-icon-1024x1024.png", 1024, 1024),
]

SCREENSHOT_SPECS: list[tuple[str, int, int, int]] = [
    ("google-play/screenshots/es-419/phone", 1080, 1920, 6),
    ("google-play/screenshots/en-US/phone", 1080, 1920, 6),
    ("google-play/screenshots/es-419/tablet", 1920, 1200, 2),
    ("google-play/screenshots/en-US/tablet", 1920, 1200, 2),
    ("apple-app-store/screenshots/es-MX/iphone-6.7", 1290, 2796, 6),
    ("apple-app-store/screenshots/en-US/iphone-6.7", 1290, 2796, 6),
    ("apple-app-store/screenshots/es-MX/iphone-6.9", 1320, 2868, 6),
    ("apple-app-store/screenshots/en-US/iphone-6.9", 1320, 2868, 6),
    ("apple-app-store/screenshots/es-MX/ipad-13", 2048, 2732, 2),
    ("apple-app-store/screenshots/en-US/ipad-13", 2048, 2732, 2),
]


def check_text_file(path: Path, limit: int, errors: list[str]) -> str | None:
    if not path.is_file():
        errors.append(f"MISSING metadata file: {path.relative_to(REPO_ROOT)}")
        return None
    raw = path.read_text(encoding="utf-8")
    raw_len = len(raw)
    stripped_len = len(raw.strip())
    ok = raw_len <= limit and stripped_len > 0
    status = "OK" if ok else "FAIL"
    print(f"  [{status}] {path.relative_to(STORE_DIR)} — {raw_len}/{limit} chars (stripped: {stripped_len})")
    if stripped_len == 0:
        errors.append(f"EMPTY metadata file: {path.relative_to(REPO_ROOT)}")
    if raw_len > limit:
        errors.append(f"TOO LONG ({raw_len} > {limit}): {path.relative_to(REPO_ROOT)}")
    return raw


def main() -> int:
    errors: list[str] = []
    warnings: list[str] = []
    require_screenshots = "--require-screenshots" in sys.argv

    print("=== Google Play Metadata ===")
    for locale in ("es-419", "en-US"):
        base = STORE_DIR / "google-play" / "metadata" / locale
        for rel, limit in PLAY_LIMITS.items():
            check_text_file(base / rel, limit, errors)

    print("\n=== Apple App Store Metadata ===")
    for locale in ("es-MX", "en-US"):
        base = STORE_DIR / "apple-app-store" / "metadata" / locale
        contents: dict[str, str] = {}
        for rel, limit in ASC_LIMITS.items():
            txt = check_text_file(base / rel, limit, errors)
            if txt is not None:
                contents[rel] = txt.strip()
        kw = contents.get("keywords.txt", "")
        if kw:
            if ", " in kw or " ," in kw:
                errors.append(f"ASC keywords contain space around comma in {locale}: {kw!r}")
            tokens = [t for t in kw.split(",") if t]
            if len(tokens) != len(set(t.lower() for t in tokens)):
                warnings.append(f"ASC keywords have duplicate entries in {locale}")
            title_words = {
                w.lower().strip("—–-,.")
                for w in (contents.get("name.txt", "") + " " + contents.get("subtitle.txt", "")).split()
            }
            overlap = sorted({t.lower() for t in tokens} & title_words)
            if overlap:
                warnings.append(f"ASC keywords repeat name/subtitle words in {locale}: {overlap}")

    print("\n=== Store Docs ===")
    for doc in (
        "google-play/DATA_SAFETY_ANSWERS.md",
        "google-play/CONTENT_RATING_ANSWERS.md",
        "apple-app-store/APP_PRIVACY_ANSWERS.md",
        "apple-app-store/APP_REVIEW_NOTES.md",
        "PLAY_STORE_SIGNING_GUIDE.md",
        "PUBLISH_CHECKLIST.md",
    ):
        p = STORE_DIR / doc
        if p.is_file() and p.stat().st_size > 200:
            print(f"  [OK] {doc} ({p.stat().st_size} bytes)")
        else:
            errors.append(f"MISSING or tiny doc: store/{doc}")

    print("\n=== Store Graphics (strict RGB, zero alpha) ===")
    for rel, ew, eh in REQUIRED_ASSETS:
        p = STORE_DIR / rel
        if not p.is_file():
            errors.append(f"MISSING asset: store/{rel}")
            continue
        with Image.open(p) as im:
            ok = im.format == "PNG" and im.size == (ew, eh) and im.mode == "RGB"
            status = "OK" if ok else "FAIL"
            print(f"  [{status}] {rel} — {im.size[0]}x{im.size[1]} format={im.format} mode={im.mode}")
            if not ok:
                errors.append(
                    f"BAD asset {rel}: got {im.format} {im.size} mode={im.mode}, expected PNG ({ew}, {eh}) mode=RGB"
                )

    print("\n=== Store Screenshots ===")
    found_any_screenshots = False
    for rel_dir, ew, eh, count in SCREENSHOT_SPECS:
        d = STORE_DIR / rel_dir
        if not d.is_dir() or not any(d.glob("*.png")):
            if require_screenshots:
                errors.append(f"MISSING screenshots in store/{rel_dir}")
            else:
                print(f"  [PENDING] {rel_dir} (awaiting Wave 3 raw captures)")
            continue
        found_any_screenshots = True
        for i in range(1, count + 1):
            p = d / f"{i:02d}.png"
            if not p.is_file():
                errors.append(f"MISSING screenshot: store/{rel_dir}/{i:02d}.png")
                continue
            with Image.open(p) as im:
                ok = im.format == "PNG" and im.size == (ew, eh) and im.mode == "RGB"
                if not ok:
                    errors.append(
                        f"BAD screenshot {rel_dir}/{i:02d}.png: {im.format} {im.size} mode={im.mode}, expected PNG ({ew}, {eh}) mode=RGB"
                    )
        print(f"  [CHECKED] {rel_dir} ({count} files expected at {ew}x{eh} RGB)")

    if not found_any_screenshots and not require_screenshots:
        print("  (Note: pass --require-screenshots after Wave 3 runs compose_screenshots.py)")

    if warnings:
        print("\n=== Warnings ===")
        for w in warnings:
            print(f"  [WARN] {w}")

    if errors:
        print(f"\nVALIDATION FAILED ({len(errors)} error(s)):", file=sys.stderr)
        for e in errors:
            print(f"  - {e}", file=sys.stderr)
        return 1

    print("\nVALIDATION PASSED.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
