## 0.2.1

* **Dark-mode ayah number fix (Classic 1405H):** `oldmadina.otf` draws every
  ayah-end rosette (`۝١`..`۝٢٨٦`) as an OpenType `COLR` v0 glyph with a
  hardcoded `#FFFFFF` inner disc and foreground (`0xFFFF`) digits. On dark
  themes (bright `inkColor`), light digits over that white disc were invisible.
  `KhattLayoutBuilder` now renders Classic 1405H rosette tokens with crisp dark
  charcoal ink when `inkColor` is bright, keeping ayah numbers high-contrast in
  both plain and Tajweed dark modes (Modern 1421H is monochrome and unaffected).

## 0.2.0

* **Color-Coded Tajweed mode** (`tajweedColors: true` on `MushafKhattPage`,
  `tajweedPalette` on `MushafKhattPage` / `KhattLayoutBuilder.build` /
  `KhattLayoutKey`) — 0 KB extra assets or data files.
* Added `TajweedClassifier`, `TajweedRule` (all 8 classic Dar Al-Ma'rifah
  categories: Ghunnah/Ikhfā'/Iqlāb, Qalqalah, Tafkhīm, Silent letters, and 4
  Madd lengths), and `TajweedPalette` (`light`, `dark`, `forInk`, `copyWith`) —
  ported from Digital Khatt's MIT-licensed `tajweed.service.ts` and verified
  character-for-character across all 604 pages (145,749 tags, 0 mismatches)
  with zero Arabic shaping drift (`0.0000 px`).
* Extended `buildJustifiedTextSpan` with optional per-character `colorByIndex`.
* Added a live **Tajweed** toggle chip to `example/` and a Tajweed showcase
  screenshot (`doc/screenshots/tajweed.webp`).

## 0.1.1

* Documentation polish: added high-DPI showcase and Classic 1405H vs Modern
  1421H comparison screenshots to `README.md` and `pubspec.yaml` (`screenshots:`),
  plus a comparison table and live pub points badge.

## 0.1.0

Initial release.

* 100% offline, pure-Flutter vector rendering of the 15-line Madani Mushaf — no
  page images, no network, no `dart:io`, and **zero third-party runtime
  dependencies** (only the Flutter SDK).
* Two Digital Khatt print editions, switchable at runtime: Classic 1405H
  (`oldmadina.otf`) and Modern 1421H (`madina.otf`), both SIL OFL 1.1.
* A line-for-line Dart port of DigitalKhatt's kashida justification engine
  (`package:quran_mushaf/justify.dart`), measured through Flutter's own text
  stack (`FlutterTextPainterShaper`) — no FFI, no Wasm.
* Exact per-word geometry: `KhattPageLayout.rectForWord`, `bandsForAyah`,
  `boundsForAyah` and `hitTest`, plus `MushafKhattPageController` for readers.
* Declarative `KhattAyahHighlight` (filled or outlined) and `KhattWordHighlight`
  (fill, outline or mistake underline) marks, page-scoped and drawn under the
  glyphs; multi-line ayahs produce one band per line.
* The full printed page: 604 pages, 114 surah cartouches, the eight-line opening
  leaves with their illuminated frame, the short closing lines of pages 600-604
  at their printed widths, and all 15 Sajdah overlines.
* Lazy font loading through `DigitalKhattFontLoader`: the `.otf` files are plain
  assets, never registered at cold start, cached per session.
* Page data shipped as plain JSON (`assets/madina_pages_v1.json`, ~300 KB
  compressed in a bundle) so the package builds for Android, iOS, macOS, Linux,
  Windows and Web.
* 8-page LRU layout cache with neighbour prefetch: a page is a pure function of
  (page, width, ink, script), so swiping back never re-justifies.
* Runnable `example/`: a 604-page RTL `PageView.builder` with script and theme
  switchers, a page jumper, example ayah/word highlights and a long press that
  reports `surah:ayah#word`.
* MIT-licensed; third-party notices for the fonts, the page text and the ported
  engine in `NOTICE.md` and `assets/LICENSE.madina_font.txt`.
