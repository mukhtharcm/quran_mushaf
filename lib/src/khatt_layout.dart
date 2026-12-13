import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'flutter_shaper.dart';
import 'font_loader.dart';
import 'justify/engine.dart';
import 'justify/hb_shaper.dart';
import 'justify/line_analyzer.dart';
import 'justify/types.dart';
import 'khatt_metrics.dart';
import 'madina_page_data.dart';
import 'tajweed.dart';

/// One painted token of a line: a word, or the ayah-end rosette.
///
/// The Mushaf is laid out one token at a time, right to left, exactly like the
/// printed page: each token keeps its own shaping (so kashida alternates and
/// harakat never cross a token boundary) and the engine's chosen space widths
/// separate them. That also makes every highlight box exact — a word's box *is*
/// its token box, no estimating from a character offset.
class KhattRun {
  /// UTF-16 offset of the token's first character in [MadinaLine.text].
  final int start;

  /// UTF-16 offset just past the token's last character.
  final int end;

  /// The frozen painter for this token, already shaped with the engine's
  /// chosen OpenType features.
  final TextPainter painter;

  /// Position of the token on the page.
  final Rect rect;

  /// The word this token carries, or null for an ayah-end rosette.
  final MadinaWordSpan? word;

  /// Creates a token run. Only `KhattLayoutBuilder` normally builds these.
  const KhattRun({
    required this.start,
    required this.end,
    required this.painter,
    required this.rect,
    this.word,
  });

  /// Releases the underlying [TextPainter]. A disposed run must not be painted.
  void dispose() => painter.dispose();
}

/// One line of a page, laid out and ready to paint.
class KhattLineLayout {
  /// The parsed source line this layout was built from.
  final MadinaLine line;

  /// Every token of the line, right to left (reading order).
  final List<KhattRun> runs;

  /// The full-page-width band this line owns, used for vertical hit testing and
  /// for drawing the surah banner.
  final Rect band;

  /// True for centred lines: surah headers, the Basmala, and a surah's short
  /// closing line that cannot be justified without absurd gaps.
  final bool centered;

  /// The width the tokens actually occupy.
  final double width;

  /// Optional overline box for a Sajdah phrase (`۩`) on this line.
  final Rect? sajdahRect;

  /// Creates a line layout. Only `KhattLayoutBuilder` normally builds these.
  const KhattLineLayout({
    required this.line,
    required this.runs,
    required this.band,
    required this.centered,
    required this.width,
    this.sajdahRect,
  });

  /// Whether this line is a surah banner drawn inside a cartouche.
  bool get isHeader => line.kind == MadinaLineKind.surahHeader;

  /// Releases every run's [TextPainter]. A disposed line must not be painted.
  void dispose() {
    for (final run in runs) {
      run.dispose();
    }
  }
}

/// A word resolved under the reader's finger.
@immutable
class KhattHit {
  /// 1-based surah number (1–114).
  final int surah;

  /// 1-based ayah number inside [surah].
  final int ayah;

  /// 1-based word index inside the ayah, as Tilawa reports it.
  final int word;

  /// Creates a hit.
  const KhattHit({required this.surah, required this.ayah, required this.word});

  @override
  String toString() => 'KhattHit($surah:$ayah#$word)';
}

/// A finished page: the text at the right size, plus every lookup the reader
/// needs — word boxes for highlights, ayah bands, and hit testing.
class KhattPageLayout {
  /// 1-based page number (1–604).
  final int pageNumber;

  /// The exact size the page paints at: [pageWidth] by the page height.
  final Size size;

  /// Page width in logical pixels; every other size is derived from it.
  final double pageWidth;

  /// The font size the body text is laid out at.
  final double fontSize;

  /// Height of one line slot, a little under twice [fontSize].
  final double slotHeight;

  /// Width of the text column (the page minus its side margins).
  final double lineWidth;

  /// Left and right page margin.
  final double horizontalPadding;

  /// Top and bottom page margin.
  final double verticalPadding;

  /// Whether this is one of the two 8-line opening leaves (pages 1–2).
  final bool isOpeningPage;

  /// Every line of the page, top to bottom.
  final List<KhattLineLayout> lines;

  /// The parsed page this layout was built from.
  final MadinaPage page;

  /// Creates a page layout. Only `KhattLayoutBuilder` normally builds these.
  KhattPageLayout({
    required this.pageNumber,
    required this.size,
    required this.pageWidth,
    required this.fontSize,
    required this.slotHeight,
    required this.lineWidth,
    required this.horizontalPadding,
    required this.verticalPadding,
    required this.isOpeningPage,
    required this.lines,
    required this.page,
  });

  /// The box of a UTF-16 range on one line: the union of every token that
  /// overlaps it.
  Rect? rectForSpan(int lineIndex, int start, int end) {
    if (lineIndex < 0 || lineIndex >= lines.length) return null;
    Rect? rectangle;
    for (final run in lines[lineIndex].runs) {
      if (run.end <= start || run.start >= end) continue;
      rectangle =
          rectangle == null ? run.rect : rectangle.expandToInclude(run.rect);
    }
    return rectangle;
  }

  /// Every line-long band an ayah covers on this page.
  List<Rect> bandsForAyah(int surah, int ayah) {
    final bands = <Rect>[];
    for (final segment in page.segmentsFor(surah, ayah)) {
      final rect = rectForSpan(segment.line, segment.start, segment.end);
      if (rect != null) bands.add(rect);
    }
    return bands;
  }

  /// The box of a single word, matched by its 1-based index inside the ayah.
  Rect? rectForWord(int surah, int ayah, int word) {
    final span = page.wordSpan(surah, ayah, word);
    if (span == null) return null;
    for (final run in lines[span.line].runs) {
      if (run.start == span.start) return run.rect;
    }
    return null;
  }

  /// The union of every band an ayah covers — used to follow a recitation.
  Rect? boundsForAyah(int surah, int ayah) {
    final bands = bandsForAyah(surah, ayah);
    if (bands.isEmpty) return null;
    var union = bands.first;
    for (final band in bands.skip(1)) {
      union = union.expandToInclude(band);
    }
    return union;
  }

  /// Resolves the word under a point in page coordinates.
  KhattHit? hitTest(Offset position) {
    var bestIndex = -1;
    var bestDistance = double.infinity;

    for (var i = 0; i < lines.length; i++) {
      final layout = lines[i];
      if (layout.runs.isEmpty || layout.line.words.isEmpty) continue;
      final band = layout.band;
      if (position.dy >= band.top && position.dy <= band.bottom) {
        bestIndex = i;
        break;
      }
      final distance = position.dy < band.top
          ? band.top - position.dy
          : position.dy - band.bottom;
      if (distance < bestDistance) {
        bestDistance = distance;
        bestIndex = i;
      }
    }
    if (bestIndex < 0) return null;

    final layout = lines[bestIndex];
    MadinaWordSpan? nearest;
    var nearestDistance = double.infinity;
    for (final run in layout.runs) {
      final word = run.word;
      if (word == null) continue;
      final rect = run.rect;
      if (position.dx >= rect.left && position.dx <= rect.right) {
        return KhattHit(surah: word.surah, ayah: word.ayah, word: word.word);
      }
      final distance = position.dx < rect.left
          ? rect.left - position.dx
          : position.dx - rect.right;
      if (distance < nearestDistance) {
        nearestDistance = distance;
        nearest = word;
      }
    }

    if (nearest == null) return null;
    return KhattHit(
      surah: nearest.surah,
      ayah: nearest.ayah,
      word: nearest.word,
    );
  }

  /// Releases every line's [TextPainter]. A disposed page must not be painted.
  void dispose() {
    for (final line in lines) {
      line.dispose();
    }
  }
}

/// Builds a [KhattPageLayout]: justifies every text line through the Digital
/// Khatt engine and freezes the result into positioned [TextPainter]s.
class KhattLayoutBuilder {
  const KhattLayoutBuilder._();

  /// A line whose tokens fill less than this share of the column is centred
  /// instead of justified. Justifying it would open gaps the printed page never
  /// has — it is a surah's short closing line, not a full line.
  static const double _centerBelowFill = 0.74;

  /// Exact printed Madani Mushaf width ratios from Digital Khatt's
  /// `qurantext.service.ts`, keyed by `pageNumber * 15 + lineIndex + 1`.
  ///
  /// Pages 1–2 taper symmetrically (45% -> 90% -> 36%) inside the opening
  /// illuminated frame; pages 600–604 carry short closing lines with fixed
  /// printed widths.
  static final Map<int, double> _madinaLineWidthRatios = <int, double>{
    // Page 1 (Al-Fatihah) & Page 2 (Al-Baqarah 1-5), lines 2..8
    for (final pageNumber in [1, 2]) ...{
      pageNumber * 15 + 2: 0.9 * 0.5,
      pageNumber * 15 + 3: 0.9 * 0.7,
      pageNumber * 15 + 4: 0.9 * 0.9,
      pageNumber * 15 + 5: 0.9 * 1.0,
      pageNumber * 15 + 6: 0.9 * 0.9,
      pageNumber * 15 + 7: 0.9 * 0.7,
      pageNumber * 15 + 8: 0.9 * 0.4,
    },
    // Short closing lines on pages 600-604
    600 * 15 + 9: 0.84,
    602 * 15 + 5: 0.61,
    602 * 15 + 15: 0.59,
    603 * 15 + 10: 0.68,
    604 * 15 + 4: 0.836,
    604 * 15 + 9: 0.836,
    604 * 15 + 14: 0.717,
    604 * 15 + 15: 0.54,
  };

  /// The 15 Madani Mushaf Sajdah verses (surah, ayah) paired with the
  /// normalized (diacritic-stripped) Arabic phrase that carries the traditional
  /// horizontal overline bar in the printed King Fahd Complex Mushaf.
  static const Map<int, List<String>> _sajdahPhrasesByAyah = {
    7 * 1000 + 206: ['يسجدون'],
    13 * 1000 + 15: ['ولله', 'يسجد'],
    16 * 1000 + 49: ['ولله', 'يسجد'],
    17 * 1000 + 107: ['يخرون', 'للاذقان', 'سجدا'],
    19 * 1000 + 58: ['خروا', 'سجدا'],
    22 * 1000 + 18: ['يسجد', 'له'],
    22 * 1000 + 77: ['واسجدوا'],
    25 * 1000 + 60: ['اسجدوا'],
    27 * 1000 + 25: ['الا', 'يسجدوا', 'لله'],
    32 * 1000 + 15: ['خروا', 'سجدا'],
    38 * 1000 + 24: ['وخر', 'راكعا'],
    41 * 1000 + 37: ['واسجدوا', 'لله'],
    53 * 1000 + 62: ['فاسجدوا', 'لله'],
    84 * 1000 + 21: ['لا', 'يسجدون'],
    96 * 1000 + 19: ['واسجد'],
  };

  /// Strips Arabic harakat, CGJ (`U+034F`), waqf/sajdah marks, and normalizes
  /// alef/hamza forms so Sajdah phrase matching is invariant to Uthmani marks.
  static String _normalizeForSajdah(String s) {
    final out = StringBuffer();
    for (final rune in s.runes) {
      // Keep only base Arabic letters (U+0621..U+064A, plus Alef Wasla U+0671).
      if (rune == 0x0671 ||
          rune == 0x0622 ||
          rune == 0x0623 ||
          rune == 0x0625) {
        out.writeCharCode(0x0627); // ا
      } else if (rune >= 0x0621 && rune <= 0x064A) {
        out.writeCharCode(rune);
      }
    }
    return out.toString();
  }

  /// Resolves the exact bounding box of the Sajdah phrase on this line, if any.
  static Rect? _findSajdahRect(List<KhattRun> runs, String lineText) {
    final wordRuns = runs.where((r) => r.word != null).toList();
    if (wordRuns.isEmpty) return null;

    // Collect distinct (surah, ayah) pairs on this line that are Sajdah ayahs.
    final checkedAyahs = <int>{};
    for (var i = 0; i < wordRuns.length; i++) {
      final w = wordRuns[i].word!;
      final key = w.surah * 1000 + w.ayah;
      final target = _sajdahPhrasesByAyah[key];
      if (target == null || checkedAyahs.contains(key)) continue;
      checkedAyahs.add(key);

      // Scan contiguous word runs belonging to this ayah for the target phrase.
      for (var start = 0; start <= wordRuns.length - target.length; start++) {
        var matched = true;
        for (var j = 0; j < target.length; j++) {
          final r = wordRuns[start + j];
          final rw = r.word!;
          if (rw.surah != w.surah || rw.ayah != w.ayah) {
            matched = false;
            break;
          }
          final tokenText = lineText.substring(r.start, r.end);
          if (_normalizeForSajdah(tokenText) != target[j]) {
            matched = false;
            break;
          }
        }
        if (matched) {
          var rect = wordRuns[start].rect;
          for (var j = 1; j < target.length; j++) {
            rect = rect.expandToInclude(wordRuns[start + j].rect);
          }
          return rect;
        }
      }
    }
    return null;
  }

  static double _lineWidthRatio(int pageNumber, int lineIndex) =>
      _madinaLineWidthRatios[pageNumber * 15 + lineIndex + 1] ?? 1.0;

  /// The body text style every Mushaf line is painted with: tight line height,
  /// even leading distribution, no synthetic tracking.
  static TextStyle textStyle({
    required double fontSize,
    required Color color,
    String fontFamily = DigitalKhattFontLoader.fontFamily,
  }) {
    return TextStyle(
      fontFamily: fontFamily,
      fontSize: fontSize,
      color: color,
      height: 1.0,
      leadingDistribution: TextLeadingDistribution.even,
    );
  }

  /// Lays [page] out at [pageWidth], justifying every text line through
  /// [shaper] and freezing the result into positioned painters.
  ///
  /// [spaceWidth] is the engine's measured width of one space, in font units
  /// (`shaper.measure(' ', const [])`); [inkColor] colours the body text and
  /// [headerInkColor] the surah banners. The font family must already be
  /// registered — call `DigitalKhattFontLoader.ensureLoaded(script)` first.
  static KhattPageLayout build({
    required MadinaPage page,
    required double pageWidth,
    required Color inkColor,
    required Color headerInkColor,
    required FlutterTextPainterShaper shaper,
    required double spaceWidth,
    String fontFamily = DigitalKhattFontLoader.fontFamily,
    TajweedPalette? tajweedPalette,
  }) {
    final fontSize = KhattPageMetrics.fontSizeFor(pageWidth);
    final lineWidth = KhattPageMetrics.lineWidthFor(pageWidth);
    final padX = pageWidth * KhattPageMetrics.horizontalMargin;
    final padY = pageWidth * KhattPageMetrics.verticalMargin;
    final lineCount = page.lines.length;
    final normalSlot = KhattPageMetrics.slotHeightFor(pageWidth);
    final fullSlots = KhattPageMetrics.linesPerPage * normalSlot;
    final pageHeight = fullSlots + 2 * padY;

    // Pages 1 and 2 keep a balanced opening rhythm (slightly roomier than
    // 15-line pages, centered vertically inside the ornate opening frame)
    // instead of stretching 8 lines across the entire page height.
    final slotHeight = page.isOpeningPage ? normalSlot * 1.18 : normalSlot;
    final openingBlockHeight = lineCount * slotHeight + normalSlot * 0.45;
    final blockTop =
        page.isOpeningPage ? padY + (fullSlots - openingBlockHeight) / 2 : padY;

    final bodyStyle =
        textStyle(fontSize: fontSize, color: inkColor, fontFamily: fontFamily);
    // Surah header calligraphy sits inside the ornamental cartouche with
    // comfortable breathing room above ascenders and below descenders/kasras.
    final headerStyle = textStyle(
      fontSize: fontSize * 0.84,
      color: headerInkColor,
      fontFamily: fontFamily,
    );
    final basmalaStyle = bodyStyle.copyWith(
      fontFeatures: const [FontFeature('basm', 1)],
    );
    final naturalSpace = spaceWidth / 1000.0 * fontSize;
    final pageTajweed =
        tajweedPalette != null ? TajweedClassifier.classifyPage(page) : null;

    final layouts = <KhattLineLayout>[];

    for (var index = 0; index < page.lines.length; index++) {
      final line = page.lines[index];
      final lineTajweed = pageTajweed != null && index < pageTajweed.length
          ? pageTajweed[index]
          : null;
      // Add a modest breathing gap below the opening surah banner on pages 1-2.
      final extraTop =
          (page.isOpeningPage && index >= 1) ? normalSlot * 0.45 : 0.0;
      final slotTop = blockTop + index * slotHeight + extraTop;
      final band = Rect.fromLTRB(
        padX,
        slotTop,
        padX + lineWidth,
        slotTop + slotHeight,
      );

      final widthRatio = _lineWidthRatio(page.number, index);
      final targetLineWidth = lineWidth * widthRatio;
      final targetPadX = padX + (lineWidth - targetLineWidth) / 2;
      final ratio = fontSize / targetLineWidth;

      switch (line.kind) {
        case MadinaLineKind.surahHeader:
          layouts.add(
            _centeredLine(
              line: line,
              span: TextSpan(text: line.text, style: headerStyle),
              band: band,
              padX: padX,
              lineWidth: lineWidth,
              slotTop: slotTop,
              slotHeight: slotHeight,
              maxWidthFraction: 0.72,
              verticalNudge: -fontSize * 0.05,
            ),
          );
        case MadinaLineKind.basmala:
          if (!page.isOpeningPage) {
            // Pages 3-604 use Digital Khatt's calligraphic `basm` feature.
            final basmalaColors = (tajweedPalette != null &&
                    lineTajweed != null &&
                    lineTajweed.isNotEmpty)
                ? {
                    for (final entry in lineTajweed.entries)
                      entry.key: tajweedPalette.colorFor(entry.value),
                  }
                : null;
            layouts.add(
              _centeredLine(
                line: line,
                span: basmalaColors == null
                    ? TextSpan(text: line.text, style: basmalaStyle)
                    : buildJustifiedTextSpan(
                        line.text,
                        basmalaStyle,
                        const [],
                        colorByIndex: basmalaColors,
                      ),
                band: band,
                padX: padX,
                lineWidth: lineWidth,
                slotTop: slotTop,
                slotHeight: slotHeight,
                maxWidthFraction: 0.72,
              ),
            );
          } else {
            // Page 2's Basmala is line 2 of the opening diamond frame.
            layouts.add(
              _justifiedLine(
                line: line,
                style: bodyStyle,
                shaper: shaper,
                spaceWidth: spaceWidth,
                ratio: ratio,
                fontSize: fontSize,
                lineWidth: targetLineWidth,
                naturalSpace: naturalSpace,
                band: band,
                padX: targetPadX,
                slotTop: slotTop,
                slotHeight: slotHeight,
                forceJustify: widthRatio < 1.0,
                words: {
                  for (final word in line.words) word.start: word,
                },
                lineTajweed: lineTajweed,
                tajweedPalette: tajweedPalette,
              ),
            );
          }
        case MadinaLineKind.ayah:
          layouts.add(
            _justifiedLine(
              line: line,
              style: bodyStyle,
              shaper: shaper,
              spaceWidth: spaceWidth,
              ratio: ratio,
              fontSize: fontSize,
              lineWidth: targetLineWidth,
              naturalSpace: naturalSpace,
              band: band,
              padX: targetPadX,
              slotTop: slotTop,
              slotHeight: slotHeight,
              forceJustify: widthRatio < 1.0,
              words: {
                for (final word in line.words) word.start: word,
              },
              lineTajweed: lineTajweed,
              tajweedPalette: tajweedPalette,
            ),
          );
      }
    }

    return KhattPageLayout(
      pageNumber: page.number,
      size: Size(pageWidth, pageHeight),
      pageWidth: pageWidth,
      fontSize: fontSize,
      slotHeight: slotHeight,
      lineWidth: lineWidth,
      horizontalPadding: padX,
      verticalPadding: padY,
      isOpeningPage: page.isOpeningPage,
      lines: layouts,
      page: page,
    );
  }

  static KhattLineLayout _centeredLine({
    required MadinaLine line,
    required InlineSpan span,
    required Rect band,
    required double padX,
    required double lineWidth,
    required double slotTop,
    required double slotHeight,
    double maxWidthFraction = 1.0,
    double verticalNudge = 0.0,
  }) {
    final painter = TextPainter(
      text: span,
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.center,
      maxLines: 1,
    )..layout();

    final maxW = lineWidth * maxWidthFraction;
    final width = math.min(painter.width, maxW);
    final left = padX + (lineWidth - width) / 2;
    final top = slotTop + (slotHeight - painter.height) / 2 + verticalNudge;
    final rect = Rect.fromLTWH(left, top, width, painter.height);

    return KhattLineLayout(
      line: line,
      runs: [
        KhattRun(
          start: 0,
          end: line.text.length,
          painter: painter,
          rect: rect,
        ),
      ],
      band: band,
      centered: true,
      width: width,
    );
  }

  static KhattLineLayout _justifiedLine({
    required MadinaLine line,
    required TextStyle style,
    required FlutterTextPainterShaper shaper,
    required double spaceWidth,
    required double ratio,
    required double fontSize,
    required double lineWidth,
    required double naturalSpace,
    required Rect band,
    required double padX,
    required double slotTop,
    required double slotHeight,
    required Map<int, MadinaWordSpan> words,
    bool forceJustify = false,
    Map<int, TajweedRule>? lineTajweed,
    TajweedPalette? tajweedPalette,
  }) {
    final info = analyzeLineForJust(line.text);
    final result = justifyLine(info, shaper, ratio, spaceWidth);
    final scale = fontSize / 1000.0;

    // Tokens in reading order: every white-space separated run on the line,
    // including the ayah-end rosette.
    final tokens = <_Token>[];
    for (final wordInfo in info.wordInfos) {
      final text = wordInfo.text;
      if (text.isEmpty) continue;
      final start = wordInfo.startIndex;
      final end = wordInfo.endIndex + 1;
      final features = <HbFeature>[];
      for (var i = start; i < end; i++) {
        final list = result.fontFeatures[i];
        if (list == null) continue;
        for (final feature in list) {
          features.add(
            HbFeature(
              tag: feature.name,
              value: feature.value,
              start: i - start,
              end: i - start + 1,
            ),
          );
        }
      }

      Map<int, Color>? tokenColors;
      if (tajweedPalette != null &&
          lineTajweed != null &&
          lineTajweed.isNotEmpty) {
        for (var i = start; i < end; i++) {
          final rule = lineTajweed[i];
          if (rule != null) {
            (tokenColors ??= <int, Color>{})[i - start] =
                tajweedPalette.colorFor(rule);
          }
        }
      }

      // `oldmadina.otf` encodes every ayah-end rosette (`۝١`..`۝٢٨٦`) as an
      // OpenType COLR v0 glyph whose inner disc is hardcoded white (`#FFFFFF`
      // in CPAL), while only the digits use foreground `0xFFFF` (`style.color`).
      // On dark themes (bright `inkColor`), light digits painted over that white
      // disc become invisible — switch the rosette token's foreground ink to
      // crisp dark charcoal so the ayah numbers stay high-contrast.
      final tokenStyle =
          style.fontFamily == MushafScript.classic1405h.fontFamily &&
                  (style.color?.computeLuminance() ?? 0.0) > 0.5 &&
                  text.contains('\u06DD')
              ? style.copyWith(color: const Color(0xFF1A1612))
              : style;

      final painter = TextPainter(
        text: buildJustifiedTextSpan(
          text,
          tokenStyle,
          features,
          colorByIndex: tokenColors,
        ),
        textDirection: TextDirection.rtl,
        maxLines: 1,
      )..layout();

      tokens.add(
        _Token(
          start: start,
          end: end,
          painter: painter,
          gapAfter: _gapAfter(line.text, end, info, result, scale),
          word: words[start],
        ),
      );
    }

    if (tokens.isEmpty) {
      return KhattLineLayout(
        line: line,
        runs: const [],
        band: band,
        centered: false,
        width: 0,
      );
    }

    var natural = 0.0;
    var engineGaps = 0.0;
    for (final token in tokens) {
      natural += token.painter.width;
      engineGaps += token.gapAfter ?? 0;
    }
    final gapCount = tokens.where((token) => token.gapAfter != null).length;
    final gapFloor = fontSize * KhattPageMetrics.minWordGapRatio;

    // The engine always stretches a line until it fills, so its spacing cannot
    // tell us whether a line is naturally full. Compare against the font's own
    // space instead: below the threshold this is a surah's short closing line,
    // which the printed page centres rather than tearing apart.
    final naturalTotal = natural + math.max(naturalSpace, gapFloor) * gapCount;

    var extraPerGap = 0.0;
    final centered =
        !forceJustify && naturalTotal < lineWidth * _centerBelowFill;
    if (!centered && gapCount > 0) {
      extraPerGap = (lineWidth - natural - engineGaps) / gapCount;
    }

    // Freeze the gap after every token, then correct the line to the column
    // width: a hair of slack is spread over the gaps, an overflow is scaled
    // down uniformly so nothing ever spills past the margin.
    final gaps = <double>[];
    var total = 0.0;
    for (final token in tokens) {
      total += token.painter.width;
      if (token.gapAfter == null) {
        gaps.add(0);
        continue;
      }
      final gap = centered
          ? math.max(naturalSpace, gapFloor)
          : math.max(gapFloor, token.gapAfter! + extraPerGap);
      gaps.add(gap);
      total += gap;
    }

    final scaleX = total > lineWidth ? lineWidth / total : 1.0;
    final top = slotTop + (slotHeight - tokens.first.painter.height) / 2;
    final runs = <KhattRun>[];

    if (centered) {
      // Right-to-left placement starting from the centered block's right edge.
      var x = padX + (lineWidth + total) / 2;
      for (var i = 0; i < tokens.length; i++) {
        final token = tokens[i];
        final w = token.painter.width;
        x -= w;
        runs.add(
          KhattRun(
            start: token.start,
            end: token.end,
            painter: token.painter,
            rect: Rect.fromLTWH(x, top, w, token.painter.height),
            word: token.word,
          ),
        );
        x -= gaps[i];
      }
    } else {
      // Right-to-left placement from the column's right edge.
      var x = padX + lineWidth;
      for (var i = 0; i < tokens.length; i++) {
        final token = tokens[i];
        final w = token.painter.width * scaleX;
        x -= w;
        runs.add(
          KhattRun(
            start: token.start,
            end: token.end,
            painter: token.painter,
            rect: Rect.fromLTWH(x, top, w, token.painter.height),
            word: token.word,
          ),
        );
        x -= gaps[i] * scaleX;
      }
    }

    final sajdahRect = _findSajdahRect(runs, line.text);

    return KhattLineLayout(
      line: line,
      runs: runs,
      band: band,
      centered: centered,
      width: centered ? total : lineWidth,
      sajdahRect: sajdahRect,
    );
  }

  /// The engine's space width after the token ending at [end], in pixels.
  static double? _gapAfter(
    String text,
    int end,
    LineTextInfo info,
    JustResultByLine result,
    double scale,
  ) {
    if (end >= text.length || text[end] != ' ') return null;
    final type = info.spaces[end];
    final spacing =
        type == SpaceType.aya ? result.ayaSpacing : result.simpleSpacing;
    return math.max(0.0, spacing * scale);
  }
}

class _Token {
  final int start;
  final int end;
  final TextPainter painter;
  final double? gapAfter;
  final MadinaWordSpan? word;

  _Token({
    required this.start,
    required this.end,
    required this.painter,
    required this.gapAfter,
    required this.word,
  });
}

/// Key of a laid-out page: page number, quantised width, ink colours and script.
@immutable
class KhattLayoutKey {
  /// 1-based page number.
  final int page;

  /// Page width, rounded to whole logical pixels.
  final int width;

  /// Body ink colour as `Color.toARGB32()`.
  final int inkColor;

  /// Surah banner ink colour as `Color.toARGB32()`.
  final int headerInkColor;

  /// The font family the page was laid out with (i.e. the script).
  final String fontFamily;

  /// Active Tajweed palette, or null when Color-Coded Tajweed is off.
  final TajweedPalette? tajweedPalette;

  /// Creates a cache key.
  const KhattLayoutKey({
    required this.page,
    required this.width,
    required this.inkColor,
    required this.headerInkColor,
    this.fontFamily = DigitalKhattFontLoader.fontFamily,
    this.tajweedPalette,
  });

  @override
  bool operator ==(Object other) =>
      other is KhattLayoutKey &&
      other.page == page &&
      other.width == width &&
      other.inkColor == inkColor &&
      other.headerInkColor == headerInkColor &&
      other.fontFamily == fontFamily &&
      other.tajweedPalette == tajweedPalette;

  @override
  int get hashCode => Object.hash(
        page,
        width,
        inkColor,
        headerInkColor,
        fontFamily,
        tajweedPalette,
      );
}

/// A small LRU of laid-out pages so swiping the Mushaf never re-justifies.
///
/// Justifying a page costs a few dozen milliseconds; the cache makes a re-visit
/// free and keeps the PageView's neighbour pages ready before they are swiped
/// to.
class KhattLayoutCache {
  KhattLayoutCache._();

  /// The process-wide cache every `MushafKhattPage` shares.
  static final KhattLayoutCache instance = KhattLayoutCache._();

  static const int _maxEntries = 8;

  final LinkedHashMap<KhattLayoutKey, KhattPageLayout> _entries =
      LinkedHashMap<KhattLayoutKey, KhattPageLayout>();

  /// How many pages are currently cached.
  int get length => _entries.length;

  /// The cached layout for [key] (refreshing its position), or null.
  KhattPageLayout? peek(KhattLayoutKey key) {
    final layout = _entries.remove(key);
    if (layout != null) _entries[key] = layout; // refresh LRU position
    return layout;
  }

  /// Stores [layout] under [key], evicting and disposing the oldest entry.
  void put(KhattLayoutKey key, KhattPageLayout layout) {
    _entries.remove(key)?.dispose();
    _entries[key] = layout;
    while (_entries.length > _maxEntries) {
      final oldest = _entries.keys.first;
      _entries.remove(oldest)?.dispose();
    }
  }

  /// Drops and disposes every cached page.
  void clear() {
    for (final layout in _entries.values) {
      layout.dispose();
    }
    _entries.clear();
  }
}
