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
