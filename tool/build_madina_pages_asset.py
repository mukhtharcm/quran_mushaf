#!/usr/bin/env python3
"""Build `assets/madina_pages_v1.json` from Digital Khatt's page data.

The Digital Khatt website ships the 15-line Madani Mushaf as a TypeScript array of
604 pages, each an array of line strings (`quranText`). This script downloads that
file, validates it against the canonical Mushaf shape (604 pages, 8 opening lines,
15 lines everywhere else, 114 surah headers, 6236 ayah-end rosettes) and writes a
compact JSON asset of just the page lines:

    {"v": 1, "pages": [["line", ...], ...]}

Word spans, surah/ayah numbers and highlight geometry are derived at runtime by
`lib/src/madina_page_data.dart`, so the asset stays small.

The file is written uncompressed on purpose: `dart:io`'s gzip decoder is not
available on the web, and every app bundler (pub tarball, APK, IPA) compresses
assets anyway, so the download stays ~300 KB.

Usage (from the repo root):

    python3 tool/build_madina_pages_asset.py

Source: https://github.com/DigitalKhatt/digitalkhatt-js (MIT)
"""

from __future__ import annotations

import gzip
import json
import re
import sys
import urllib.request
from pathlib import Path

SOURCE_URL = (
    "https://raw.githubusercontent.com/DigitalKhatt/digitalkhatt-js/main/"
    "apps/site-angular/src/app/services/quran_text_madina.ts"
)
OUT_PATH = Path(__file__).resolve().parent.parent / "assets/madina_pages_v1.json"

TOTAL_PAGES = 604
AYAH_MARK = "\u06dd"  # END OF AYAH rosette
ARABIC_INDIC = "٠١٢٣٤٥٦٧٨٩"
TOTAL_AYAHS = 6236
TOTAL_SURAHS = 114

_STRING = re.compile(r"^'((?:[^\\]|\\.)*)',?$")


def fetch_source(url: str) -> str:
    with urllib.request.urlopen(url, timeout=60) as response:
        return response.read().decode("utf-8")


def parse_pages(source: str) -> list[list[str]]:
    """Parse the `quranText` array literal into one list of lines per page."""
    start = source.index("let quranText = ")
    body = source[start + len("let quranText = ") :]
    body = body[: body.rindex("]")]

    pages: list[list[str]] = []
    current: list[str] | None = None
    for raw_line in body.splitlines():
        line = raw_line.strip()
        if line == "[":
            current = []
            continue
        if line == "],":
            if current is not None:
                pages.append(current)
                current = None
            continue
        match = _STRING.match(line)
        if match and current is not None:
            current.append(match.group(1).replace("\\'", "'"))
    return pages


def arabic_number(token: str) -> int:
    return int("".join(str(ARABIC_INDIC.index(ch)) for ch in token[len(AYAH_MARK) :]))


def validate(pages: list[list[str]]) -> None:
    assert len(pages) == TOTAL_PAGES, f"expected {TOTAL_PAGES} pages, got {len(pages)}"
    for index, page in enumerate(pages):
        expected = 8 if index < 2 else 15
        assert len(page) == expected, (
            f"page {index + 1}: expected {expected} lines, got {len(page)}"
        )

    headers = sum(
        1 for page in pages for line in page if line.startswith("سُورَةُ")
    )
    assert headers == TOTAL_SURAHS, f"expected {TOTAL_SURAHS} surah headers, got {headers}"

    ayahs = 0
    for page in pages:
        for line in page:
            for token in line.split(" "):
                if token.startswith(AYAH_MARK):
                    ayahs += 1
                    arabic_number(token)  # must parse
    assert ayahs == TOTAL_AYAHS, f"expected {TOTAL_AYAHS} ayahs, got {ayahs}"


def main() -> int:
    pages = parse_pages(fetch_source(SOURCE_URL))
    validate(pages)

    payload = json.dumps(
        {"v": 1, "pages": pages}, ensure_ascii=False, separators=(",", ":")
    ).encode("utf-8")
    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    OUT_PATH.write_bytes(payload)

    size = OUT_PATH.stat().st_size
    packed = len(gzip.compress(payload, compresslevel=9))
    print(
        f"wrote {OUT_PATH} ({size} bytes, {size / 1024:.0f} KB; "
        f"{packed} bytes, {packed / 1024:.0f} KB once a bundler compresses it) "
        f"for {len(pages)} pages / {TOTAL_AYAHS} ayahs"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
