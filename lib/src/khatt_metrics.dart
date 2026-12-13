import 'dart:math' as math;

/// Geometry of a printed 15-line Madani Mushaf page, expressed as fractions of
/// the page width so a page can be rendered at any size without re-measuring.
///
/// The proportions mirror the printed Mushaf the Digital Khatt layout targets:
/// a line fills the text column at 17.8× the font size, and a line slot is a
/// little under twice the font size. Everything else is page margin.
class KhattPageMetrics {
  const KhattPageMetrics._();

  /// Horizontal margin on each side, as a fraction of the page width.
  static const double horizontalMargin = 0.055;

  /// Top and bottom margin, as a fraction of the page width.
  static const double verticalMargin = 0.06;

  /// `lineWidth = fontSize * lineWidthRatio` — the Digital Khatt layout ratio.
  static const double lineWidthRatio = 17.8;

  /// Line slot height, as a multiple of the font size.
  static const double slotRatio = 1.82;

  /// The narrowest a word gap may get, in ems. The font's own space is only
  /// 0.1 em, which lets a word's madda and hamza strokes run into its
  /// neighbour; the printed page always keeps them clear.
  static const double minWordGapRatio = 0.24;

  /// The number of lines on a normal page (pages 3–604).
  static const int linesPerPage = 15;

  /// The number of lines on the two opening pages (1–2).
  static const int openingLinesPerPage = 8;

  /// The width of the text column for a page of [pageWidth].
  static double lineWidthFor(double pageWidth) =>
      pageWidth * (1 - 2 * horizontalMargin);

  /// The font size a page of [pageWidth] is laid out at.
  static double fontSizeFor(double pageWidth) =>
      lineWidthFor(pageWidth) / lineWidthRatio;

  /// The height of one line slot.
  static double slotHeightFor(double pageWidth) =>
      fontSizeFor(pageWidth) * slotRatio;

  /// The full page height for a page of [pageWidth] with [lineCount] lines.
  static double heightFor(double pageWidth, {required int lineCount}) {
    final contentHeight = slotHeightFor(pageWidth) * lineCount;
    return contentHeight + 2 * pageWidth * verticalMargin;
  }

  /// The page width whose [lineCount]-line page is exactly [height] tall.
  static double widthForHeight(double height, {required int lineCount}) {
    final slots = slotHeightFor(1) * lineCount;
    final margins = 2 * verticalMargin;
    return math.max(1.0, height / (slots + margins));
  }

  /// Width / height of a full 15-line page.
  static double get pageAspectRatio =>
      1 /
      (slotRatio * linesPerPage / lineWidthRatio * (1 - 2 * horizontalMargin) +
          2 * verticalMargin);
}
