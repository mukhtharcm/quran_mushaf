import 'package:flutter/widgets.dart';

import 'font_loader.dart';
import 'justify/hb_shaper.dart';

/// An [HbShaper] backed by Flutter's own text stack — no HarfBuzz FFI, no Wasm,
/// no extra native build.
///
/// The justification engine only ever asks the shaper for two things: the
/// advance width of a string under a set of OpenType features, and the font's
/// vertical metrics. Flutter's [TextPainter] answers both exactly the way the
/// painter will later draw the same string, so justification and rendering can
/// never disagree about the script's shaping.
///
/// Measurement runs at a large nominal size (100 px → 1000 font units, the
/// DigitalKhatt em) and is converted back to font units, which keeps the
/// engine's `unitsPerEm == 1000` maths intact.
class FlutterTextPainterShaper extends HbShaper {
  /// Creates a shaper that measures text in [fontFamily]. The family must
  /// already be registered with the engine (see `DigitalKhattFontLoader`).
  FlutterTextPainterShaper({
    this.fontFamily = DigitalKhattFontLoader.fontFamily,
  });

  /// The registered font family every measurement uses.
  final String fontFamily;

  static const double _measureFontSize = 100.0;
  static const double _scale = 1000.0 / _measureFontSize;

  @override
  int get unitsPerEm => 1000;

  /// Real metrics of `madina.otf` (ascender 1500, descender -700 at 1000 UPEM).
  @override
  ({int ascender, int descender}) get fontMetrics =>
      (ascender: 1500, descender: -700);

  /// Glyph-level shaping is not needed by this app: the renderer draws text
  /// through Flutter, so only [measure] is used. Keeping the contract explicit
  /// avoids pretending an outline pipeline exists.
  @override
  List<HbGlyph> shape(String text, List<HbFeature> features) => const [];

  @override
  List<OutlineCommand> glyphOutline(int glyphId) => const [];

  @override
  int measure(String text, List<HbFeature> features) {
    final painter = TextPainter(
      text: buildJustifiedTextSpan(
        text,
        TextStyle(fontFamily: fontFamily, fontSize: _measureFontSize),
        features,
      ),
      textDirection: TextDirection.rtl,
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return (width * _scale).round();
  }
}

/// Builds the styled span for one Mushaf line: the line text split into runs
/// that each carry their own OpenType features and space widths.
///
/// A run boundary only ever splits the string, never changes its style: every
/// run keeps the same [fontFamily], [fontSize], [color] and height. That is what
/// keeps Arabic cursive joining, harakat placement and mark positioning intact —
/// the engine's `cv*` features do the stretching, not per-run geometry.
///
/// [spaceExtraByIndex] adds extra advance (in the style's pixels) to the space
/// character at that UTF-16 index. [features] are [HbFeature] ranges over the
/// same string; out-of-range or open-ended ranges are clamped to the text.
/// [colorByIndex] optionally overrides the ink colour of individual characters
/// (used by Color-Coded Tajweed mode without disturbing cursive shaping).
TextSpan buildJustifiedTextSpan(
  String text,
  TextStyle style,
  List<HbFeature> features, {
  Map<int, double>? spaceExtraByIndex,
  Map<int, Color>? colorByIndex,
}) {
  final hasSpaces = spaceExtraByIndex != null && spaceExtraByIndex.isNotEmpty;
  final hasColors = colorByIndex != null && colorByIndex.isNotEmpty;
  if (features.isEmpty && !hasSpaces && !hasColors) {
    return TextSpan(text: text, style: style);
  }

  // Expand the feature ranges into a per-character list.
  final perChar = <int, List<FontFeature>>{};
  for (final feature in features) {
    final start = feature.start.clamp(0, text.length);
    final end = (feature.end < 0 || feature.end > text.length)
        ? text.length
        : feature.end;
    if (end <= start) continue;
    for (var i = start; i < end; i++) {
      final entry = perChar.putIfAbsent(i, () => <FontFeature>[]);
      final fontFeature = FontFeature(feature.tag, feature.value);
      if (!entry.contains(fontFeature)) entry.add(fontFeature);
    }
  }

  final runs = <InlineSpan>[];
  final buffer = StringBuffer();
  List<FontFeature>? runFeatures;
  double? runSpacing;
  Color? runColor;

  bool sameFeatures(List<FontFeature>? a, List<FontFeature>? b) {
    if (a == null && b == null) return true;
    if (a == null || b == null || a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void flush() {
    if (buffer.isEmpty) return;
    var runStyle = style;
    if (runFeatures != null && runFeatures.isNotEmpty) {
      runStyle = runStyle.copyWith(fontFeatures: runFeatures);
    }
    if (runSpacing != null && runSpacing != 0) {
      runStyle = runStyle.copyWith(letterSpacing: runSpacing);
    }
    if (runColor != null) {
      runStyle = runStyle.copyWith(color: runColor);
    }
    runs.add(TextSpan(text: buffer.toString(), style: runStyle));
    buffer.clear();
  }

  for (var i = 0; i < text.length; i++) {
    final featuresAtChar = perChar[i];
    final spacing = spaceExtraByIndex?[i];
    final color = colorByIndex?[i];
    if (!sameFeatures(featuresAtChar, runFeatures) ||
        spacing != runSpacing ||
        color != runColor) {
      flush();
      runFeatures = featuresAtChar;
      runSpacing = spacing;
      runColor = color;
    }
    buffer.write(text[i]);
  }
  flush();

  return TextSpan(style: style, children: runs);
}
