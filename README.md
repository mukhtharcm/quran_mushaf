# quran_mushaf

[![pub package](https://img.shields.io/pub/v/quran_mushaf.svg)](https://pub.dev/packages/quran_mushaf)
[![pub points](https://img.shields.io/pub/points/quran_mushaf)](https://pub.dev/packages/quran_mushaf/score)
[![CI](https://github.com/mukhtharcm/quran_mushaf/actions/workflows/ci.yml/badge.svg)](https://github.com/mukhtharcm/quran_mushaf/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

A **100% offline, pure-Flutter** renderer for the 15-line Madani Mushaf, drawn
as crisp vector calligraphy from the **Digital Khatt** OpenType fonts — **~1.7 MB
compressed**, zero page images, zero native dependencies, zero `dart:io`, and
**Wasm-ready** across all 6 Flutter platforms.

![quran_mushaf showcase: Page 1 Light opening frame, Page 3 Sepia exact ayah & word highlights, Page 604 Dark Surah cartouches](https://raw.githubusercontent.com/mukhtharcm/quran_mushaf/main/doc/screenshots/showcase.webp)

Two calligraphic editions ship inside the package (**Classic 1405H** and
**Modern 1421H**), every line is justified by a pure-Dart port of Digital
Khatt's curvilinear kashida engine, and every word keeps its own exact glyph
bounding box — so ayah bands, recitation tracking, and mistake underlines land
directly on the letters.

## Why `quran_mushaf`?

| Approach | Bundle / Download | Zoom & HiDPI | Word Highlights | Native Deps | Platforms |
| --- | --- | --- | --- | --- | --- |
| **`quran_mushaf`** | **~1.7 MB** *(both editions)* | Crisp vector at any DPI | Exact glyph boxes | **Zero** | Android, iOS, Web (**Wasm**), macOS, Linux, Windows |
| WebP / PNG page scans | 75–115 MB | Raster (blurs on zoom) | External pixel map | None | All |
| 604-font QCF packs | 60+ MB *(604 `.ttf` files)* | Vector | Glyph-index map | None | Heavy startup / asset overhead |

> **Credits:** the fonts are **DigitalKhatt New Madina / Old Madina** by
> [Amine Anane](https://github.com/DigitalKhatt) and **Tarteel Inc.** (SIL OFL
> 1.1); the page text and the justification engine come from
> [DigitalKhatt/digitalkhatt-js](https://github.com/DigitalKhatt/digitalkhatt-js)
> (MIT). See [NOTICE.md](NOTICE.md).

## Features

- **604 pages, 15 lines, exactly as printed** — surah cartouches, the eight-line
  opening leaves with their illuminated frame, the short closing lines of
  pages 600–604 at their printed widths, and all 15 Sajdah overlines.
- **Two print editions** — `MushafScript.classic1405h` (`oldmadina.otf`) and
  `MushafScript.modern1421h` (`madina.otf`), switchable at runtime.
- **Color-Coded Tajweed (0 KB extra assets)** — rule-based Tajweed colouring
  (`tajweedColors: true`) covering all 8 Dar Al-Ma'rifah categories (Ghunnah,
  Qalqalah, Tafkhīm, silent letters, and 4 Madd durations), with auto Light/Dark
  palettes (`TajweedPalette.light` / `.dark`) and zero Arabic shaping drift.
- **True kashida justification** — a line-for-line Dart port of DigitalKhatt's
  `just.service.ts`, measured with Flutter's own text stack
  (`FlutterTextPainterShaper`). No FFI, no Wasm, no HarfBuzz build step.
- **Exact word geometry** — `rectForWord`, `bandsForAyah`, `boundsForAyah` and
  `hitTest` answer in page coordinates, so highlights are drawn under the
  glyphs and a long press resolves the exact `surah:ayah#word`.
- **Any size, instantly** — a page is a pure function of (page, width, ink,
  script), cached in an 8-page LRU with neighbour prefetch; swiping back is free.
- **Lazy fonts** — the 2.3 MB and 6.5 MB fonts are plain assets, never registered
  at cold start; each edition loads on first use.
- **Every platform** — Android, iOS, macOS, Linux, Windows and **Web** (no
  `dart:io` anywhere in `lib/`).

## Installation

```bash
flutter pub add quran_mushaf
```

No setup, no permissions, no assets to copy: the fonts and the page data come
with the package and are bundled automatically.

## Quick start

```dart
import 'package:flutter/material.dart';
import 'package:quran_mushaf/quran_mushaf.dart';

class ReaderPage extends StatelessWidget {
  const ReaderPage({super.key, required this.pageNumber});

  final int pageNumber;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return Center(
          child: MushafKhattPage(
            pageNumber: pageNumber, // 1..604
            width: width,
            inkColor: const Color(0xFF1E1914),
          ),
        );
      },
    );
  }
}
```

`MushafKhattPage.width` is the *page* width: the widget scales the calligraphy,
the margins and the height from it. `MushafKhattPage.heightFor(width, page)` and
`KhattPageMetrics.pageAspectRatio` tell you how tall the box will be before you
build it.

A full 604-page, right-to-left reader — with a script switcher, three themes and
a page jumper — is in [`example/lib/main.dart`](example/lib/main.dart):

```dart
Directionality(
  textDirection: TextDirection.rtl, // page 1 on the right, swipe left to advance
  child: PageView.builder(
    itemCount: MadinaPageData.totalPages,
    itemBuilder: (context, index) => MushafKhattPage(
      pageNumber: index + 1,
      width: width,
      script: script,
      inkColor: ink,
      paperColor: paper,
    ),
  ),
)
```

## Color-Coded Tajweed

![Color-Coded Tajweed on Page 2 & Page 3 in Paper and Dark modes](https://raw.githubusercontent.com/mukhtharcm/quran_mushaf/main/doc/screenshots/tajweed.webp)

Pass `tajweedColors: true` to highlight all 8 Tajweed rule categories directly
from the Uthmani script (**0 KB extra fonts or data files**). The palette adapts
automatically to light or dark ink via `TajweedPalette.forInk`, or you can pass
your own `TajweedPalette`:

```dart
MushafKhattPage(
  pageNumber: 2,
  width: width,
  inkColor: ink,
  paperColor: paper,
  tajweedColors: true,
  // Optional: override any of the 8 rule colours
  tajweedPalette: TajweedPalette.light.copyWith(
    ghunnah: const Color(0xFF00A650),
  ),
);
```

## Script switching

![Classic Madani 1405H (oldmadina.otf) vs Modern Madani 1421H (madina.otf) on Page 187](https://raw.githubusercontent.com/mukhtharcm/quran_mushaf/main/doc/screenshots/scripts.webp)

```dart
MushafScript script = MushafScript.classic1405h; // 1405H, bolder, upright
// MushafScript.modern1421h                      // 1421H, lighter Naskh

MushafKhattPage(
  pageNumber: 1,
  width: width,
  inkColor: ink,
  script: script,
);
```

The font for the chosen edition is loaded and registered on first use; both may
be loaded in the same session. `MushafScript.fromId('modern_1421h')` restores a
persisted choice, and `MushafScript.id` / `.label` / `.subtitle` are ready to
drop into a settings row.

If you build layouts yourself, wait for the font first:

```dart
await DigitalKhattFontLoader.ensureLoaded(MushafScript.modern1421h);
```

## Ayah and word highlights

Highlights are declarative and page-scoped: a highlight only paints on the page
it names, so a reader can hand a whole session's marks to every page.

```dart
MushafKhattPage(
  pageNumber: 3,
  width: width,
  inkColor: ink,
  // A filled band over Al-Baqarah 2:9 ...
  ayahHighlights: const [
    KhattAyahHighlight(page: 3, surah: 2, ayah: 9, color: Color(0xFF1565C0)),
  ],
  // ... an outline over 2:11 ...
  outlinedAyahHighlights: const [
    KhattAyahHighlight(
      page: 3, surah: 2, ayah: 11, color: Color(0xFF8A642E), outlined: true,
    ),
  ],
  // ... and a mistake underline on word 3 of 2:14.
  wordHighlights: const [
    KhattWordHighlight(
      page: 3, surah: 2, ayah: 14, word: 3,
      color: Color(0xFFC62828), underline: true,
    ),
  ],
  onLongPressAyah: (surah, ayah, details) => print('$surah:$ayah'),
);
```

An ayah that crosses lines produces one band per line — never a box spanning the
page. `word` is the 1-based index inside the ayah, the same index Tilawa reports.

## Themes

The page has no Material dependency and no `ColorFilter`: you pass the ink, the
paper and the accent, so light, sepia and dark are just three sets of colours.

```dart
const light = (paper: Color(0xFFFAF6EE), ink: Color(0xFF1E1914));
const sepia = (paper: Color(0xFFF3E4C4), ink: Color(0xFF3B2A12));
const dark  = (paper: Color(0xFF151310), ink: Color(0xFFECE3D5));
```

On a dark page the painter lightens highlight colours automatically so they stay
legible against dark paper.

## Following a recitation (Tilawa)

`quran_mushaf` is the renderer half of the Tilawa pairing; it has no dependency
on it.

```dart
final controller = MushafKhattPageController();

MushafKhattPage(
  pageNumber: page,
  width: width,
  inkColor: ink,
  controller: controller,
  wordHighlights: [/* from TilawaWordUpdate */],
);

// Where does the ayah the reader just reached sit on this page?
final Rect? box = controller.boundsForAyah(surah, ayah);
// The word box for a Mistake Checker underline:
final Rect? wordBox = controller.boundsForWord(surah, ayah, word);
```

`controller.layout` is the live `KhattPageLayout`; `onReady` fires once it
exists, so a recitation follower can scroll to an ayah the moment its box is
known. Use [`tilawa_flutter`](https://pub.dev/packages/tilawa_flutter) for the
recognition side.

## Assets, size and lazy loading

| Asset | Size on disk | Compressed in a pub tarball / APK / IPA |
| --- | --- | --- |
| `assets/madina.otf` (Modern 1421H) | 2.3 MB | ~590 KB |
| `assets/oldmadina.otf` (Classic 1405H) | 6.5 MB | ~750 KB |
| `assets/madina_pages_v1.json` (604 pages) | 1.4 MB | ~300 KB |

The whole package is ~10.6 MB unpacked and ~1.6 MB in a tarball, an APK or an
IPA, because OpenType outlines compress unusually well.

- The JSON is shipped uncompressed as a plain asset so the package builds on the
  web too; every bundler still stores it compressed, so the download stays ~300 KB.
- The `.otf` files are declared under `flutter: assets:`, **not** `fonts:` — the
  engine never registers them at launch. `DigitalKhattFontLoader` loads an edition
  on demand and caches it for the session, so a reader who never opens the Mushaf
  pays nothing.
- Only one page's painters are alive at rest: the layout cache keeps 8 pages and
  disposes the rest.

## API at a glance

| Symbol | What it is |
| --- | --- |
| `MushafKhattPage` | The page widget: text, frame, highlights, gestures. |
| `MushafKhattPageController` | Live layout, ayah and word boxes. |
| `KhattAyahHighlight`, `KhattWordHighlight` | Declarative marks. |
| `KhattPageLayout`, `KhattLineLayout`, `KhattRun`, `KhattHit` | Geometry and hit testing. |
| `KhattLayoutBuilder`, `KhattLayoutCache`, `KhattLayoutKey` | Build and cache pages outside the widget. |
| `KhattPageMetrics` | Page proportions for any width. |
| `MadinaPageData`, `MadinaPage`, `MadinaLine`, `MadinaWordSpan`, `MadinaAyahSegment` | The parsed 604-page text. |
| `MushafScript`, `DigitalKhattFontLoader` | The two print editions. |
| `FlutterTextPainterShaper`, `buildJustifiedTextSpan` | Shaping through Flutter's text stack. |

`package:quran_mushaf/justify.dart` exposes the justification engine on its own
(`analyzeLineForJust`, `justifyLine`, `HbShaper`, `HbFeature`, ...) for other
Arabic layouts and proofing tools.

## Credits and licensing

- **Package code:** MIT — see [LICENSE](LICENSE).
- **`madina.otf` / `oldmadina.otf`:** DigitalKhatt New Madina / Old Madina,
  Copyright © 2020–2024 Amine Anane, © 2024 Tarteel Inc., **SIL OFL 1.1**
  (Reserved Font Names respected; the fonts are redistributed unmodified).
- **`madina_pages_v1.json`** and the ported `just.service.ts` / geometry:
  [DigitalKhatt/digitalkhatt-js](https://github.com/DigitalKhatt/digitalkhatt-js),
  **MIT**.

The full text of every third-party licence ships inside the package as
`assets/LICENSE.madina_font.txt` and is summarised in [NOTICE.md](NOTICE.md);
include them in your app's licences screen, as OFL 1.1 requires when you
redistribute the fonts.
