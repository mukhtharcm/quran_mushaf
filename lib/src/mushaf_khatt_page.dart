import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'flutter_shaper.dart';
import 'font_loader.dart';
import 'khatt_layout.dart';
import 'khatt_metrics.dart';
import 'madina_page_data.dart';
import 'tajweed.dart';

/// One ayah to mark on a page.
@immutable
class KhattAyahHighlight {
  /// The 1-based page this highlight belongs to; ignored on other pages.
  final int page;

  /// 1-based surah number (1–114).
  final int surah;

  /// 1-based ayah number inside [surah].
  final int ayah;

  /// The highlight colour; the painter softens it on dark pages.
  final Color color;

  /// Draw a border instead of a wash (a place the reader is no longer sure of).
  final bool outlined;

  /// Creates an ayah highlight.
  const KhattAyahHighlight({
    required this.page,
    required this.surah,
    required this.ayah,
    required this.color,
    this.outlined = false,
  });

  @override
  bool operator ==(Object other) =>
      other is KhattAyahHighlight &&
      other.page == page &&
      other.surah == surah &&
      other.ayah == ayah &&
      other.color == color &&
      other.outlined == outlined;

  @override
  int get hashCode => Object.hash(page, surah, ayah, color, outlined);
}

/// One word (or one mistake) to mark inside a single ayah.
///
/// [word] is 1-based inside the ayah, as reported by Tilawa v2.
@immutable
class KhattWordHighlight {
  /// The 1-based page this highlight belongs to; ignored on other pages.
  final int page;

  /// 1-based surah number (1–114).
  final int surah;

  /// 1-based ayah number inside [surah].
  final int ayah;

  /// 1-based word index inside the ayah.
  final int word;

  /// The highlight colour; the painter softens it on dark pages.
  final Color color;

  /// Outline instead of fill.
  final bool outlined;

  /// A crisp bottom underline plus a soft tint, for the Mistake Checker.
  final bool underline;

  /// Creates a word highlight.
  const KhattWordHighlight({
    required this.page,
    required this.surah,
    required this.ayah,
    required this.word,
    required this.color,
    this.outlined = false,
    this.underline = false,
  });

  @override
  bool operator ==(Object other) =>
      other is KhattWordHighlight &&
      other.page == page &&
      other.surah == surah &&
      other.ayah == ayah &&
      other.word == word &&
      other.color == color &&
      other.outlined == outlined &&
      other.underline == underline;

  @override
  int get hashCode =>
      Object.hash(page, surah, ayah, word, color, outlined, underline);
}

/// Lets the reader reach into a rendered page: the current layout (for scroll
/// following) and where an ayah sits on it.
class MushafKhattPageController {
  /// The layout of the page this controller is attached to, once it exists.
  KhattPageLayout? layout;

  /// The box an ayah covers on the page, in page coordinates.
  Rect? boundsForAyah(int surah, int ayah) =>
      layout?.boundsForAyah(surah, ayah);

  /// The box of one word, in page coordinates.
  Rect? boundsForWord(int surah, int ayah, int word) =>
      layout?.rectForWord(surah, ayah, word);
}

/// A single page of the 15-line Madani Mushaf, drawn as text — no images, no
/// network, no download.
///
/// The page fills [width] and is [height] tall; the caller lays out the box
/// (see [heightFor]). All the calligraphy comes from `assets/quran/madina.otf`
/// loaded on demand, and every line is justified at build time by the ported
/// Digital Khatt engine, then cached so swiping back is instant.
class MushafKhattPage extends StatefulWidget {
  /// Creates a page widget.
  ///
  /// [pageNumber] is 1–604 and [width] drives every size on the page. The
  /// Digital Khatt font for [script] and the page data are loaded lazily on
  /// first use; [placeholder] is shown until they are ready.
  const MushafKhattPage({
    super.key,
    required this.pageNumber,
    required this.width,
    required this.inkColor,
    this.script = MushafScript.classic1405h,
    this.tajweedColors = false,
    this.tajweedPalette,
    this.paperColor,
    this.accentColor,
    this.ayahHighlights = const [],
    this.outlinedAyahHighlights = const [],
    this.wordHighlights = const [],
    this.showFrame = true,
    this.controller,
    this.onReady,
    this.onTap,
    this.onDoubleTap,
    this.onLongPressAyah,
    this.placeholder,
  });

  /// The 1-based page number to render (1–604).
  final int pageNumber;

  /// Page width in logical pixels. Everything else scales from it.
  final double width;

  /// The calligraphy colour. Light on a dark page, dark on a light one — no
  /// `ColorFilter` involved, the glyphs are simply inked in this colour.
  final Color inkColor;

  /// Which Digital Khatt Madani print edition to render (`1405H` or `1421H`).
  final MushafScript script;

  /// Whether to colour letters by Tajweed pronunciation rules (Ghunnah,
  /// Qalqalah, Tafkhīm, silent letters, and Madd lengths).
  ///
  /// Uses [tajweedPalette] when provided, otherwise picks
  /// [TajweedPalette.forInk] automatically from [inkColor].
  final bool tajweedColors;

  /// Optional custom [TajweedPalette] used when [tajweedColors] is `true`.
  final TajweedPalette? tajweedPalette;

  /// Optional paper behind the text. Null leaves the reader's background.
  final Color? paperColor;

  /// Frame, surah banners and ornament colour. Defaults to a muted ink.
  final Color? accentColor;

  /// Filled ayah bands to draw under the text on this page.
  final List<KhattAyahHighlight> ayahHighlights;

  /// Outlined ayah bands to draw under the text on this page.
  final List<KhattAyahHighlight> outlinedAyahHighlights;

  /// Word-sized marks (word highlight, outline or mistake underline).
  final List<KhattWordHighlight> wordHighlights;

  /// Draw the traditional opening frame on pages 1–2. Pages 3–604 are always
  /// borderless, like modern Madani Mushaf readers.
  final bool showFrame;

  /// Lets a reader query the layout and ayah/word boxes after the page is
  /// painted.
  final MushafKhattPageController? controller;

  /// Called (after the frame) once the page has been laid out, so the reader
  /// can scroll to an ayah the moment its box exists.
  final ValueChanged<KhattPageLayout>? onReady;

  /// Called on a tap anywhere on the page.
  final VoidCallback? onTap;

  /// Called on a double tap anywhere on the page.
  final VoidCallback? onDoubleTap;

  /// Long-press, already resolved to the ayah under the finger.
  final void Function(int surah, int ayah, LongPressStartDetails details)?
      onLongPressAyah;

  /// Shown while the font and page data load (the first page only, and only a
  /// few frames).
  final Widget? placeholder;

  /// The height of a page of [pageNumber] rendered at [width].
  ///
  /// Every page of the Mushaf is the same size, including the eight-line
  /// opening leaves: their lines are spread over the same text block.
  static double heightFor(double width, int pageNumber) {
    return KhattPageMetrics.heightFor(
      width,
      lineCount: KhattPageMetrics.linesPerPage,
    );
  }

  @override
  State<MushafKhattPage> createState() => MushafKhattPageState();
}

/// State of a [MushafKhattPage]; rarely needed directly, except by global keys
/// and tests.
class MushafKhattPageState extends State<MushafKhattPage> {
  static final Map<MushafScript, FlutterTextPainterShaper> _shapers = {};
  static final Map<MushafScript, double> _spaceWidths = {};

  static FlutterTextPainterShaper _shaperFor(MushafScript script) =>
      _shapers[script] ??= FlutterTextPainterShaper(
        fontFamily: script.fontFamily,
      );

  static double _spaceWidthFor(MushafScript script) => _spaceWidths[script] ??=
      _shaperFor(script).measure(' ', const []).toDouble();

  Future<KhattPageLayout>? _layoutFuture;
  KhattPageLayout? _layout;
  KhattLayoutKey? _layoutKey;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  TajweedPalette? get _activeTajweedPalette => widget.tajweedColors
      ? (widget.tajweedPalette ?? TajweedPalette.forInk(widget.inkColor))
      : null;

  @override
  void didUpdateWidget(covariant MushafKhattPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pageNumber != widget.pageNumber ||
        oldWidget.width.roundToDouble() != widget.width.roundToDouble() ||
        oldWidget.inkColor != widget.inkColor ||
        oldWidget.script != widget.script ||
        oldWidget.tajweedColors != widget.tajweedColors ||
        oldWidget.tajweedPalette != widget.tajweedPalette) {
      _resolve();
    }
  }

  KhattLayoutKey get _key => KhattLayoutKey(
        page: widget.pageNumber,
        width: widget.width.roundToDouble().toInt(),
        inkColor: widget.inkColor.toARGB32(),
        headerInkColor: widget.inkColor.toARGB32(),
        fontFamily: widget.script.fontFamily,
        tajweedPalette: _activeTajweedPalette,
      );

  /// Resolves the page now when the font and data are already in memory
  /// (every page after the first), otherwise waits for them.
  void _resolve() {
    final key = _key;
    if (_layoutKey == key && (_layout != null || _layoutFuture != null)) {
      return;
    }
    _layoutKey = key;

    final cached = KhattLayoutCache.instance.peek(key);
    if (cached != null) {
      _adopt(cached);
      return;
    }

    final data = MadinaPageData.cached;
    if (data != null && DigitalKhattFontLoader.isLoaded(widget.script)) {
      final layout = _buildLayout(data, widget.width.roundToDouble(), key);
      _adopt(layout);
      return;
    }

    _layout = null;
    _layoutFuture = _loadAndBuild(key, widget.script);
  }

  Future<KhattPageLayout> _loadAndBuild(
    KhattLayoutKey key,
    MushafScript script,
  ) async {
    await DigitalKhattFontLoader.ensureLoaded(script);
    final data = await MadinaPageData.instance();
    final existing = KhattLayoutCache.instance.peek(key);
    if (existing != null) {
      _adopt(existing);
      return existing;
    }
    final layout =
        _buildLayout(data, widget.width.roundToDouble(), key, script: script);
    _adopt(layout);
    return layout;
  }

  KhattPageLayout _buildLayout(
    MadinaPageData data,
    double width,
    KhattLayoutKey key, {
    MushafScript? script,
  }) {
    final activeScript = script ?? widget.script;
    final shaper = _shaperFor(activeScript);
    final spaceWidth = _spaceWidthFor(activeScript);
    final layout = KhattLayoutBuilder.build(
      page: data.page(widget.pageNumber),
      pageWidth: width,
      inkColor: widget.inkColor,
      headerInkColor: widget.inkColor,
      shaper: shaper,
      spaceWidth: spaceWidth,
      fontFamily: activeScript.fontFamily,
      tajweedPalette: key.tajweedPalette,
    );
    KhattLayoutCache.instance.put(key, layout);
    _prefetchNeighbours(data, width, key, activeScript);
    return layout;
  }

  void _adopt(KhattPageLayout layout) {
    _layout = layout;
    widget.controller?.layout = layout;
    final ready = widget.onReady;
    if (ready != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ready(layout);
      });
    }
  }

  /// Warms the page either side so a swipe never waits on a justification.
  void _prefetchNeighbours(
    MadinaPageData data,
    double width,
    KhattLayoutKey current,
    MushafScript script,
  ) {
    for (final page in [widget.pageNumber + 1, widget.pageNumber - 1]) {
      if (page < 1 || page > MadinaPageData.totalPages) continue;
      final key = KhattLayoutKey(
        page: page,
        width: current.width,
        inkColor: current.inkColor,
        headerInkColor: current.headerInkColor,
        fontFamily: script.fontFamily,
        tajweedPalette: current.tajweedPalette,
      );
      if (KhattLayoutCache.instance.peek(key) != null) continue;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (KhattLayoutCache.instance.peek(key) != null) return;
        KhattLayoutCache.instance.put(
          key,
          KhattLayoutBuilder.build(
            page: data.page(page),
            pageWidth: width,
            inkColor: widget.inkColor,
            headerInkColor: widget.inkColor,
            shaper: _shaperFor(script),
            spaceWidth: _spaceWidthFor(script),
            fontFamily: script.fontFamily,
            tajweedPalette: current.tajweedPalette,
          ),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final layout = _layout;
    if (layout != null) {
      return _buildPage(layout);
    }

    return FutureBuilder<KhattPageLayout>(
      future: _layoutFuture,
      builder: (context, snapshot) {
        final ready = snapshot.data ?? _layout;
        if (ready == null) {
          return SizedBox(
            width: widget.width,
            height: MushafKhattPage.heightFor(widget.width, widget.pageNumber),
            child: widget.placeholder,
          );
        }
        return _buildPage(ready);
      },
    );
  }

  Widget _buildPage(KhattPageLayout layout) {
    widget.controller?.layout = layout;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onDoubleTap: widget.onDoubleTap,
      onLongPressStart: widget.onLongPressAyah == null
          ? null
          : (details) {
              final hit = layout.hitTest(details.localPosition);
              if (hit != null) {
                widget.onLongPressAyah!(hit.surah, hit.ayah, details);
              }
            },
      child: SizedBox.fromSize(
        size: layout.size,
        child: RepaintBoundary(
          child: CustomPaint(
            size: layout.size,
            painter: KhattPagePainter(
              layout: layout,
              inkColor: widget.inkColor,
              paperColor: widget.paperColor,
              accentColor: widget.accentColor,
              ayahHighlights: widget.ayahHighlights,
              outlinedAyahHighlights: widget.outlinedAyahHighlights,
              wordHighlights: widget.wordHighlights,
              showFrame: widget.showFrame,
            ),
          ),
        ),
      ),
    );
  }
}

/// Paints a laid-out page: paper, frame, highlight bands, text, banners.
///
/// Highlights are drawn *under* the glyphs, exactly like a print highlight, and
/// every one of them is positioned from the real paragraph boxes
/// (`TextPainter.getBoxesForSelection`) — never from an estimate.
class KhattPagePainter extends CustomPainter {
  /// Creates a painter for an already laid-out [layout].
  KhattPagePainter({
    required this.layout,
    required this.inkColor,
    required this.paperColor,
    required this.accentColor,
    required this.ayahHighlights,
    required this.outlinedAyahHighlights,
    required this.wordHighlights,
    required this.showFrame,
  });

  /// The page geometry and frozen, justified text to draw.
  final KhattPageLayout layout;

  /// The calligraphy colour.
  final Color inkColor;

  /// The paper colour; null leaves whatever is behind the page.
  final Color? paperColor;

  /// Frame, banner and ornament colour; defaults to a muted [inkColor].
  final Color? accentColor;

  /// Filled ayah bands, drawn under the glyphs.
  final List<KhattAyahHighlight> ayahHighlights;

  /// Outlined ayah bands, drawn under the glyphs.
  final List<KhattAyahHighlight> outlinedAyahHighlights;

  /// Word-sized marks, drawn under the glyphs.
  final List<KhattWordHighlight> wordHighlights;

  /// Whether the opening frame is allowed on pages 1–2.
  final bool showFrame;

  bool get _isDark => inkColor.computeLuminance() > 0.5;

  Color get _accent => accentColor ?? inkColor.withValues(alpha: 0.55);

  @override
  void paint(Canvas canvas, Size size) {
    final pageRect = Offset.zero & size;

    if (paperColor != null) {
      canvas.drawRect(pageRect, Paint()..color = paperColor!);
    }
    if (showFrame) {
      _paintFrame(canvas, pageRect);
    }

    for (final highlight in ayahHighlights) {
      if (highlight.page != layout.pageNumber) continue;
      _paintAyahBands(canvas, highlight.surah, highlight.ayah, highlight.color,
          outlined: false);
    }
    for (final highlight in outlinedAyahHighlights) {
      if (highlight.page != layout.pageNumber) continue;
      _paintAyahBands(canvas, highlight.surah, highlight.ayah, highlight.color,
          outlined: true);
    }
    for (final highlight in wordHighlights) {
      if (highlight.page != layout.pageNumber) continue;
      _paintWord(canvas, highlight);
    }

    _paintText(canvas);
  }

  void _paintFrame(Canvas canvas, Rect page) {
    // Standard pages 3–604 sit on clean borderless paper so the calligraphy
    // owns the full width, just like modern Madani Mushaf readers.
    // Only the two opening leaves (Al-Fatihah & Al-Baqarah 1–5) carry the
    // traditional layered Madani opening frame around their centered block.
    if (!layout.isOpeningPage || layout.lines.isEmpty) return;

    final pad = layout.fontSize * 0.72;
    final contentRect = Rect.fromLTRB(
      layout.horizontalPadding - pad * 0.55,
      layout.lines.first.band.top - pad,
      layout.horizontalPadding + layout.lineWidth + pad * 0.55,
      layout.lines.last.band.bottom + pad,
    );

    final stroke = math.max(1.0, layout.pageWidth * 0.0028);
    final bandGap = math.max(4.0, layout.pageWidth * 0.011);
    final outer = contentRect.inflate(bandGap);
    final inner = contentRect;

    // Subtle warm gold/accent wash inside the double-rule border band.
    final bandPath = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(outer)
      ..addRect(inner);
    canvas.drawPath(
      bandPath,
      Paint()..color = _accent.withValues(alpha: _isDark ? 0.14 : 0.09),
    );

    // Crisp outer and inner hairline rules (sharp classic corners).
    final outerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke * 1.25
      ..color = _accent.withValues(alpha: _isDark ? 0.55 : 0.58);
    final innerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke * 0.85
      ..color = _accent.withValues(alpha: _isDark ? 0.42 : 0.45);
    canvas.drawRect(outer, outerPaint);
    canvas.drawRect(inner, innerPaint);

    // Corner square medallions with centered diamonds at all four corners.
    final cornerSize = bandGap * 1.35;
    final cornerFill = Paint()
      ..color = _accent.withValues(alpha: _isDark ? 0.24 : 0.16);
    final diamondPaint = Paint()
      ..color = _accent.withValues(alpha: _isDark ? 0.70 : 0.65);

    final corners = <Offset>[
      Offset(outer.left + cornerSize / 2, outer.top + cornerSize / 2),
      Offset(outer.right - cornerSize / 2, outer.top + cornerSize / 2),
      Offset(outer.left + cornerSize / 2, outer.bottom - cornerSize / 2),
      Offset(outer.right - cornerSize / 2, outer.bottom - cornerSize / 2),
    ];
    for (final c in corners) {
      final box =
          Rect.fromCenter(center: c, width: cornerSize, height: cornerSize);
      canvas.drawRect(box, cornerFill);
      canvas.drawRect(box, innerPaint);
      _drawDiamond(canvas, c, cornerSize * 0.26, diamondPaint);
    }
  }

  void _paintAyahBands(
    Canvas canvas,
    int surah,
    int ayah,
    Color color, {
    required bool outlined,
  }) {
    final bands = layout.bandsForAyah(surah, ayah);
    if (bands.isEmpty) return;

    final vertical = layout.fontSize * 0.16;
    final horizontal = layout.fontSize * 0.12;
    final radius = Radius.circular(layout.fontSize * 0.22);
    final adjusted = outlined || _isDark
        ? (_isDark && !outlined
            ? Color.lerp(color, const Color(0xFFFFFFFF), 0.35)!
            : color)
        : color;

    for (final band in bands) {
      final rect = Rect.fromLTRB(
        band.left - horizontal,
        band.top - vertical,
        band.right + horizontal,
        band.bottom + vertical,
      );
      final rrect = RRect.fromRectAndRadius(rect, radius);
      if (outlined) {
        canvas.drawRRect(
          rrect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1.2, layout.fontSize * 0.045)
            ..color = adjusted.withValues(alpha: 0.7),
        );
      } else {
        canvas.drawRRect(
          rrect,
          Paint()..color = adjusted.withValues(alpha: _isDark ? 0.30 : 0.16),
        );
      }
    }
  }

  void _paintWord(Canvas canvas, KhattWordHighlight highlight) {
    final rect = layout.rectForWord(
      highlight.surah,
      highlight.ayah,
      highlight.word,
    );
    if (rect == null) return;

    final vertical = layout.fontSize * 0.16;
    final horizontal = layout.fontSize * 0.10;
    final padded = Rect.fromLTRB(
      rect.left - horizontal,
      rect.top - vertical,
      rect.right + horizontal,
      rect.bottom + vertical,
    );
    final rrect = RRect.fromRectAndRadius(
      padded,
      Radius.circular(layout.fontSize * 0.20),
    );
    final color = _isDark && !highlight.underline
        ? Color.lerp(highlight.color, const Color(0xFFFFFFFF), 0.25)!
        : highlight.color;

    if (highlight.underline) {
      canvas.drawRRect(
        rrect,
        Paint()..color = color.withValues(alpha: _isDark ? 0.26 : 0.16),
      );
      final thickness = math.max(1.8, layout.fontSize * 0.055);
      final y = padded.bottom - thickness * 0.9;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(
            padded.left + thickness,
            y,
            padded.right - thickness,
            y + thickness,
          ),
          Radius.circular(thickness / 2),
        ),
        Paint()..color = color.withValues(alpha: 0.95),
      );
      return;
    }

    if (highlight.outlined) {
      canvas.drawRRect(
        rrect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.3, layout.fontSize * 0.05)
          ..color = color.withValues(alpha: 0.9),
      );
    } else {
      canvas.drawRRect(
        rrect,
        Paint()..color = color.withValues(alpha: _isDark ? 0.34 : 0.24),
      );
    }
  }

  void _paintText(Canvas canvas) {
    for (final line in layout.lines) {
      if (line.isHeader) {
        _paintSurahBanner(canvas, line);
      }
      if (line.sajdahRect != null) {
        _paintSajdahOverline(canvas, line.sajdahRect!);
      }
      for (final run in line.runs) {
        final natural = run.painter.width;
        canvas.save();
        canvas.translate(run.rect.left, run.rect.top);
        if (natural > 0 && (natural - run.rect.width).abs() > 0.01) {
          canvas.scale(run.rect.width / natural, 1.0);
        }
        run.painter.paint(canvas, Offset.zero);
        canvas.restore();
      }
    }
  }

  void _paintSajdahOverline(Canvas canvas, Rect wordRect) {
    final stroke = math.max(1.1, layout.fontSize * 0.036);
    final y = wordRect.top - layout.fontSize * 0.06;
    canvas.drawLine(
      Offset(wordRect.left + stroke, y),
      Offset(wordRect.right - stroke, y),
      Paint()
        ..color = inkColor.withValues(alpha: 0.78)
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  void _paintSurahBanner(Canvas canvas, KhattLineLayout line) {
    final fullLeft = layout.horizontalPadding;
    final fullRight = layout.horizontalPadding + layout.lineWidth;
    final cy = line.band.center.dy;
    final h = math.min(line.band.height * 0.94, layout.fontSize * 1.62);
    final halfH = h / 2;
    final stroke = math.max(0.85, layout.fontSize * 0.028);
    final innerGap = math.max(2.6, h * 0.11);

    final outerRect =
        Rect.fromLTRB(fullLeft, cy - halfH, fullRight, cy + halfH);
    final innerRect = Rect.fromLTRB(
      fullLeft + innerGap,
      cy - halfH + innerGap,
      fullRight - innerGap,
      cy + halfH - innerGap,
    );

    // Subtle warm cartouche background spanning the full column width.
    canvas.drawRect(
      outerRect,
      Paint()..color = _accent.withValues(alpha: _isDark ? 0.16 : 0.08),
    );
    canvas.drawRect(
      innerRect,
      Paint()..color = _accent.withValues(alpha: _isDark ? 0.10 : 0.05),
    );

    // Classic double horizontal rules + crisp frame lines.
    final outerStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke * 1.15
      ..color = _accent.withValues(alpha: _isDark ? 0.58 : 0.56);
    final innerStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke * 0.75
      ..color = _accent.withValues(alpha: _isDark ? 0.36 : 0.38);

    canvas.drawRect(outerRect, outerStroke);
    canvas.drawRect(innerRect, innerStroke);

    // Decorative end-cap medallions on the left and right flanks of the banner.
    final capWidth = h * 0.95;
    final capFill = Paint()
      ..color = _accent.withValues(alpha: _isDark ? 0.24 : 0.14);
    final diamondPaint = Paint()
      ..color = _accent.withValues(alpha: _isDark ? 0.72 : 0.65);

    for (final isLeft in [true, false]) {
      final capRect = isLeft
          ? Rect.fromLTRB(outerRect.left, outerRect.top,
              outerRect.left + capWidth, outerRect.bottom)
          : Rect.fromLTRB(outerRect.right - capWidth, outerRect.top,
              outerRect.right, outerRect.bottom);
      canvas.drawRect(capRect, capFill);
      canvas.drawRect(capRect, innerStroke);
      _drawDiamond(canvas, capRect.center, h * 0.22, diamondPaint);

      // Subtle inner point pointing toward the surah title.
      final tipX = isLeft ? capRect.right + h * 0.26 : capRect.left - h * 0.26;
      final baseX = isLeft ? capRect.right : capRect.left;
      final bracket = Path()
        ..moveTo(baseX, innerRect.top)
        ..lineTo(tipX, cy)
        ..lineTo(baseX, innerRect.bottom);
      canvas.drawPath(bracket, innerStroke);
    }
  }

  void _drawDiamond(Canvas canvas, Offset center, double radius, Paint paint) {
    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..lineTo(center.dx + radius, center.dy)
      ..lineTo(center.dx, center.dy + radius)
      ..lineTo(center.dx - radius, center.dy)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant KhattPagePainter oldDelegate) {
    return !identical(oldDelegate.layout, layout) ||
        oldDelegate.inkColor != inkColor ||
        oldDelegate.paperColor != paperColor ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.showFrame != showFrame ||
        !_sameAyahHighlights(oldDelegate.ayahHighlights, ayahHighlights) ||
        !_sameAyahHighlights(
          oldDelegate.outlinedAyahHighlights,
          outlinedAyahHighlights,
        ) ||
        !_sameWordHighlights(oldDelegate.wordHighlights, wordHighlights);
  }

  static bool _sameAyahHighlights(
    List<KhattAyahHighlight> a,
    List<KhattAyahHighlight> b,
  ) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static bool _sameWordHighlights(
    List<KhattWordHighlight> a,
    List<KhattWordHighlight> b,
  ) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
