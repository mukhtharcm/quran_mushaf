/// Data model + constants for the kashida justification engine.
///
/// Ported from the MIT-licensed DigitalKhatt website's `just.service.ts` and
/// `qurantext.service.ts` (https://github.com/DigitalKhatt/digitalkhatt-js).
/// Names are kept close to the originals so the port stays auditable against
/// the TypeScript source; Dart conventions (lowerCamel enums) are applied.
///
/// This file has no Flutter or app dependencies: it is pure Dart and can be
/// used on its own.
library;

import 'hb_shaper.dart';

/// The em size the engine measures against, in font units. The DigitalKhatt
/// fonts are 1000 UPEM, so measuring at 1000 keeps shaping scale == 1.
const int kFontSize = 1000;

/// How a white space on a line is counted when the line is stretched.
enum SpaceType {
  /// An ordinary word gap.
  simple,

  /// A gap that borders an ayah-end rosette or an Arabic-Indic digit; the
  /// printed page keeps these slightly wider.
  aya,
}

/// Mushaf layouts the engine knows about.
///
/// Order matters: [newMadinah] is the default (the `/digitalmushaf` landing
/// page of the DigitalKhatt site), backed by `madina.otf`.
enum MushafLayoutType {
  /// Modern 1421H Madinah print, 15 lines, `madina.otf`.
  newMadinah,

  /// Classic 1405H Madinah print, `oldmadina.otf`.
  oldMadinah,

  /// Indo-Pak 15-line layout.
  indoPak15Lines,
}

/// Outcome of attempting to apply a feature set to a word, mirroring the TS
/// `AppliedResult` enum.
enum AppliedResult {
  /// The features changed nothing measurable.
  noChange,

  /// The word grew, as intended.
  positive,

  /// The word would overflow its column; the attempt is rejected.
  overflow,

  /// The placement is forbidden by the kashida rules; the attempt is rejected.
  forbiden,
}

/// Kashida stretch families, in the priority order the engine tries them.
/// Numeric values mirror the TS enum (used only as map keys / identity).
enum StretchType {
  /// No stretch applied.
  none,

  /// Stretch on a beh-family letter.
  beh,

  /// Stretch on a final ascendant letter (alef, dal, kaf, lam, ...).
  finaAscendant,

  /// Stretch on any other letter that accepts a kashida.
  otherKashidas,

  /// Stretch after a kaf.
  kaf,

  /// A second kashida inside a different sub-word.
  secondKashidaNotSameSubWord,

  /// A second kashida inside the same sub-word.
  secondKashidaSameSubWord,
}

/// A resolved OpenType feature (tag + value) applied at a character index.
class TextFontFeatures {
  /// The OpenType feature tag, e.g. `cv01` or `bism`.
  String name;

  /// The feature value: 1 to switch a stylistic set on, 0 to switch it off.
  int value;

  /// Creates a feature entry.
  TextFontFeatures(this.name, this.value);

  /// An independent copy, safe to mutate.
  TextFontFeatures clone() => TextFontFeatures(name, value);
}

/// A maximal joined sub-run within a word (split at right-no-join letters /
/// hamza).
class SubWordInfo {
  /// The sub-word's text, base (joining) letters only.
  String baseText;

  /// Offsets of [baseText]'s letters inside the parent `WordInfo.text`.
  final List<int> baseIndexes;

  /// Creates a sub-word, empty unless a [baseText] is supplied.
  SubWordInfo({this.baseText = '', List<int>? baseIndexes})
      : baseIndexes = baseIndexes ?? <int>[];
}

/// A whitespace-delimited word on a line, with its "base" (joining) letters and
/// sub-words pre-computed for kashida matching.
class WordInfo {
  /// UTF-16 index of the word's first character in the line.
  int startIndex;

  /// UTF-16 index of the word's last character in the line.
  int endIndex;

  /// The word exactly as it appears in the line, harakat included.
  String text;

  /// Only the base (joining) letters of [text], in order.
  String baseText;

  /// Offsets of [baseText]'s letters relative to [startIndex].
  final List<int> baseIndexes;

  /// The joined sub-runs of [baseText].
  final List<SubWordInfo> subwords;

  /// Creates a word record. The analyser fills the derived fields.
  WordInfo({
    required this.startIndex,
    required this.endIndex,
    this.text = '',
    this.baseText = '',
    List<int>? baseIndexes,
    List<SubWordInfo>? subwords,
  })  : baseIndexes = baseIndexes ?? <int>[],
        subwords = subwords ?? <SubWordInfo>[];
}

/// The analyzed structure of a single line, independent of any shaping.
class LineTextInfo {
  /// The line exactly as it will be drawn.
  final String lineText;

  /// UTF-16 indexes of the white spaces the engine treats as ayah gaps.
  final List<int> ayaSpaceIndexes;

  /// UTF-16 indexes of the ordinary word gaps.
  final List<int> simpleSpaceIndexes;

  /// Every white space on the line with its [SpaceType].
  final Map<int, SpaceType> spaces;

  /// Every word on the line, in reading order (right to left).
  final List<WordInfo> wordInfos;

  /// Global features applied to the whole line (e.g. `bism` on the basmala
  /// lines of pages 1–2). Null when none.
  final List<HbFeature>? features;

  /// Creates a line analysis. Usually produced by `analyzeLineForJust`.
  LineTextInfo({
    required this.lineText,
    required this.ayaSpaceIndexes,
    required this.simpleSpaceIndexes,
    required this.spaces,
    required this.wordInfos,
    this.features,
  });
}

/// Per-word running layout state during justification.
class LayoutResult {
  /// The current advance width of the word, in font units.
  double parWidth;

  /// Which stretch types have been applied to this word, keyed by family.
  /// Value is `[subWordIndex, characterIndexInSubWord]`.
  final Map<StretchType, List<int>> appliedKashidas;

  /// Creates the state for a word that currently measures [parWidth].
  LayoutResult({
    required this.parWidth,
    Map<StretchType, List<int>>? appliedKashidas,
  }) : appliedKashidas = appliedKashidas ?? <StretchType, List<int>>{};
}

/// Mutable accumulator threaded through the lookup passes.
class JustInfo {
  /// OpenType features accumulated so far, keyed by character index.
  Map<int, List<TextFontFeatures>> fontFeatures;

  /// The width the line must fill, in font units.
  final double desiredWidth;

  /// The width the line currently measures, in font units.
  double textLineWidth;

  /// Per-word running state, one entry per `WordInfo`.
  final List<LayoutResult> layoutResults;

  /// The shaper used to measure candidate feature sets.
  final HbShaper shaper;

  /// Features applied to the whole line.
  final List<HbFeature> lineFeatures;

  /// Creates the accumulator for one line.
  JustInfo({
    required this.fontFeatures,
    required this.desiredWidth,
    required this.textLineWidth,
    required this.layoutResults,
    required this.shaper,
    required this.lineFeatures,
  });
}

/// The justification result for one line, consumed by the renderer.
class JustResultByLine {
  /// OpenType features to apply, keyed by character index in the line.
  final Map<int, List<TextFontFeatures>> fontFeatures;

  /// The width of an ordinary word gap, in font units.
  final double simpleSpacing;

  /// The width of a gap that borders an ayah-end rosette, in font units.
  final double ayaSpacing;

  /// Horizontal scale the line needs, 1.0 when no correction is required.
  final double xScale;

  /// Creates a line result.
  JustResultByLine({
    required this.fontFeatures,
    required this.simpleSpacing,
    required this.ayaSpacing,
    required this.xScale,
  });
}

// ── Letter classes (UTF-16; all BMP so JS/Dart code-unit indexing matches) ──

/// Letters that join only on their right side (alef, dal, thal, ra, zay, waw,
/// hamza, ta marbuta, ...).
const String rightNoJoinLetters = 'آاٱأإدذرزوؤءة';

/// Letters that join on both sides.
const String dualJoinLetters = 'بتثجحخسشصضطظعغفقكلمنهيئى';

/// Letters whose final form carries an ascender, the first choice for a
/// kashida.
const String finalAscendant = 'آادذٱأإكلهة';

/// Code units of all "base" (joining) letters — the union of dual-join and
/// right-no-join letters. Built once.
final Set<int> bases = () {
  final s = <int>{};
  for (var i = 0; i < dualJoinLetters.length; i++) {
    s.add(dualJoinLetters.codeUnitAt(i));
  }
  for (var i = 0; i < rightNoJoinLetters.length; i++) {
    s.add(rightNoJoinLetters.codeUnitAt(i));
  }
  return s;
}();
