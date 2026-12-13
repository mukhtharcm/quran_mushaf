import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// What a line of a Madani Mushaf page is.
enum MadinaLineKind {
  /// `سُورَةُ ...` — the banner that opens a surah.
  surahHeader,

  /// The standalone Basmala that opens every surah but Al-Fatihah (where it is
  /// ayah 1) and At-Tawbah (which has none).
  basmala,

  /// Qur'an text: one or more ayahs, possibly continuing from / to another page.
  ayah,
}

/// One word of one ayah, located inside a [MadinaLine].
///
/// [word] is 1-based inside the ayah, matching the word index Tilawa v2 reports
/// (`MushafWordHighlight.word`). [start]/[end] are UTF-16 offsets in
/// [MadinaLine.text], ready for `TextPainter.getBoxesForSelection`. [line] is
/// the 0-based line index on the page.
@immutable
class MadinaWordSpan {
  /// 0-based line index on the page.
  final int line;

  /// 1-based surah number (1–114).
  final int surah;

  /// 1-based ayah number inside [surah].
  final int ayah;

  /// 1-based word index inside the ayah, as Tilawa reports it.
  final int word;

  /// UTF-16 offset of the word's first character in [MadinaLine.text].
  final int start;

  /// UTF-16 offset just past the word's last character in [MadinaLine.text].
  final int end;

  /// Creates a word span. All fields are required; use the parsed page data.
  const MadinaWordSpan({
    required this.line,
    required this.surah,
    required this.ayah,
    required this.word,
    required this.start,
    required this.end,
  });

  @override
  String toString() =>
      'MadinaWordSpan($surah:$ayah#$word line $line [$start,$end))';
}

/// The ayah-end rosette (`۝` + Arabic-Indic digits) that closes an ayah.
@immutable
class MadinaAyahMark {
  /// 1-based ayah number the rosette closes.
  final int ayah;

  /// UTF-16 offset of the rosette's first character in [MadinaLine.text].
  final int start;

  /// UTF-16 offset just past the rosette in [MadinaLine.text].
  final int end;

  /// Creates an ayah-end mark.
  const MadinaAyahMark({
    required this.ayah,
    required this.start,
    required this.end,
  });
}

/// A contiguous stretch of one line that belongs to a single ayah.
///
/// One ayah usually produces several segments (one per line it crosses), which
/// is exactly what a drawn highlight band needs: a band per line, never a box
/// spanning the whole page.
@immutable
class MadinaAyahSegment {
  /// 0-based line index on the page.
  final int line;

  /// 1-based surah number (1–114).
  final int surah;

  /// 1-based ayah number inside [surah].
  final int ayah;

  /// UTF-16 offsets in the line text, ayah-end rosette included.
  final int start;

  /// UTF-16 offset just past this stretch in the line text.
  final int end;

  /// Creates an ayah segment.
  const MadinaAyahSegment({
    required this.line,
    required this.surah,
    required this.ayah,
    required this.start,
    required this.end,
  });

  @override
  String toString() =>
      'MadinaAyahSegment($surah:$ayah line $line [$start,$end))';
}

/// One laid-out line of a page: its text, its kind, and (for text lines) every
/// word span with its surah/ayah/word address.
@immutable
class MadinaLine {
  /// The raw line text exactly as it appears in the printed Mushaf, in Uthmani
  /// script with full harakat.
  final String text;

  /// What this line is: a surah banner, a Basmala, or Qur'an text.
  final MadinaLineKind kind;

  /// The surah the line belongs to. Null only before the first header.
  final int? surah;

  /// Every word on this line, in reading (right to left) order.
  final List<MadinaWordSpan> words;

  /// Every ayah-end rosette on this line, in reading order.
  final List<MadinaAyahMark> marks;

  /// Creates a line. Only [MadinaPageData] normally builds these.
  const MadinaLine({
    required this.text,
    required this.kind,
    required this.surah,
    this.words = const [],
    this.marks = const [],
  });

  /// Whether this is a Qur'an text line (as opposed to a banner or Basmala).
  bool get isText => kind == MadinaLineKind.ayah;

  /// The Basmala line gets the font's `bism` OpenType feature.
  bool get isBasmala => kind == MadinaLineKind.basmala;
}

/// A parsed page of the 604-page, 15-line Madani Mushaf.
class MadinaPage {
  /// 1-based page number (1–604).
  final int number;

  /// Every line of the page, top to bottom.
  final List<MadinaLine> lines;

  /// Every contiguous ayah stretch on the page, in reading order.
  final List<MadinaAyahSegment> segments;

  final Map<int, List<MadinaAyahSegment>> _segmentsByAyah;
  final Map<int, List<MadinaWordSpan>> _wordsByAyah;

  MadinaPage._({
    required this.number,
    required this.lines,
    required this.segments,
    required Map<int, List<MadinaAyahSegment>> segmentsByAyah,
    required Map<int, List<MadinaWordSpan>> wordsByAyah,
  })  : _segmentsByAyah = segmentsByAyah,
        _wordsByAyah = wordsByAyah;

  /// The 8-line opening pages of the printed Mushaf (Al-Fatihah, Al-Baqarah 1-5).
  bool get isOpeningPage => number <= 2;

  /// Every line stretch of [surah]:[ayah] that this page carries.
  List<MadinaAyahSegment> segmentsFor(int surah, int ayah) =>
      _segmentsByAyah[_key(surah, ayah)] ?? const [];

  /// Every word of [surah]:[ayah] that this page carries, in reading order.
  List<MadinaWordSpan> wordsFor(int surah, int ayah) =>
      _wordsByAyah[_key(surah, ayah)] ?? const [];

  /// The span of a 1-based word inside an ayah, or null when the page does not
  /// carry that word.
  MadinaWordSpan? wordSpan(int surah, int ayah, int word) {
    for (final span in wordsFor(surah, ayah)) {
      if (span.word == word) return span;
    }
    return null;
  }

  /// Every surah that has a header on this page.
  Iterable<int> get surahsWithHeader => lines
      .where((line) => line.kind == MadinaLineKind.surahHeader)
      .map((line) => line.surah!);

  /// The ayah under a text offset on a line (used by long-press resolution).
  MadinaWordSpan? wordAt(int lineIndex, int offset) {
    if (lineIndex < 0 || lineIndex >= lines.length) return null;
    final words = lines[lineIndex].words;
    if (words.isEmpty) return null;

    MadinaWordSpan? nearest;
    var nearestDistance = 1 << 30;
    for (final word in words) {
      if (offset >= word.start && offset < word.end) return word;
      final distance =
          offset < word.start ? word.start - offset : offset - (word.end - 1);
      if (distance < nearestDistance) {
        nearestDistance = distance;
        nearest = word;
      }
    }
    return nearest;
  }

  static int _key(int surah, int ayah) => surah * 1000 + ayah;
}

/// The whole 604-page Mushaf: raw page lines plus lazily parsed pages.
///
/// The asset is a JSON document of just the line strings:
/// `{"v": 1, "pages": [["...", ...], ...]}`. Word spans, ayah segments and
/// surah/ayah addresses are derived here, so the asset carries the text once
/// and nothing else.
///
/// It is declared as a plain (uncompressed) Flutter asset with the package
/// prefix (`packages/quran_mushaf/assets/madina_pages_v1.json`), which lets the
/// package build for **all** platforms including the web: nothing here touches
/// `dart:io`. Bundlers still store the asset compressed — a pub tarball, an APK
/// and an IPA each hold it at roughly 300 KB — so the downloaded app is no
/// bigger than a gzipped copy would be.
///
/// Pages are parsed on demand from the nearest page checkpoint, which keeps a
/// cold jump to page 500 in the low milliseconds and holds only a small LRU of
/// parsed pages in memory.
class MadinaPageData {
  MadinaPageData._(this._pages, this._checkpoints);

  /// Pages in the Mushaf: 604.
  static const int totalPages = 604;

  /// Surahs in the Mushaf: 114.
  static const int totalSurahs = 114;

  /// Ayahs in the Mushaf: 6236.
  static const int totalAyahs = 6236;

  /// The bundled page-data asset, as Flutter resolves it for a package asset.
  static const String assetPath =
      'packages/quran_mushaf/assets/madina_pages_v1.json';

  /// The exact standalone Basmala line used by the Madani page data
  /// (Shadda `0651` before Fatha `064E`).
  static const String basmalaText =
      'ب\u0650س\u0652م\u0650 \u0671لل\u0651\u064eه\u0650 '
      '\u0671لر\u0651\u064eح\u0652م\u064e\u0670ن\u0650 '
      '\u0671لر\u0651\u064eح\u0650يم\u0650';

  /// The prefix every surah banner line starts with (`سُورَةُ`).
  static const String surahHeaderPrefix = 'سُورَةُ';

  /// The ayah-end rosette code point, `۝` END OF AYAH.
  static const int ayahMark = 0x06DD;

  static const int _maxCachedPages = 32;

  final List<List<String>> _pages;
  final List<_PageCheckpoint> _checkpoints;
  final LinkedHashMap<int, MadinaPage> _cache =
      LinkedHashMap<int, MadinaPage>();

  static Future<MadinaPageData>? _instance;
  static MadinaPageData? _loaded;

  /// Loads (once) and returns the shared Mushaf data.
  ///
  /// The first call reads the bundled asset; every later call returns the same
  /// future, so a `FutureBuilder` per page costs nothing.
  static Future<MadinaPageData> instance() {
    return _instance ??= _load().then(
      (data) => data,
      onError: (Object error, StackTrace stack) {
        _instance = null;
        Error.throwWithStackTrace(error, stack);
      },
    );
  }

  /// Test hook: drop the decoded data so a suite can reload from the asset.
  @visibleForTesting
  static void resetForTesting() {
    _instance = null;
    _loaded = null;
  }

  /// Parses a `madina_pages_v1.json` document (the asset's own format) into
  /// page data, without touching the asset bundle.
  ///
  /// Useful for unit tests and for hosts that ship or fetch their own copy of
  /// the same file. The returned instance is standalone: it does not become
  /// [cached] and does not affect [instance].
  ///
  /// Throws a [StateError] when the document is not exactly [totalPages] pages.
  static MadinaPageData loadFromJsonString(String source) {
    final json = jsonDecode(source) as Map<String, dynamic>;
    final rawPages = (json['pages'] as List<dynamic>)
        .map((page) => (page as List<dynamic>).cast<String>())
        .toList(growable: false);
    if (rawPages.length != totalPages) {
      throw StateError(
        'Mushaf asset has ${rawPages.length} pages, expected $totalPages',
      );
    }
    final data = MadinaPageData._(rawPages, _buildCheckpoints(rawPages));
    return data;
  }

  static Future<MadinaPageData> _load() async {
    final source = await _readAsset(assetPath);
    return _loaded = loadFromJsonString(source);
  }

  /// Reads a bundled asset of this package, accepting either the package
  /// prefixed key (`packages/quran_mushaf/assets/...`) that a host app resolves
  /// or the bare key (`assets/...`) that the package's own `flutter test`
  /// bundle uses.
  static Future<String> _readAsset(String path) async {
    try {
      return await rootBundle.loadString(path);
    } catch (_) {
      final bare = path.replaceFirst('packages/quran_mushaf/', '');
      if (bare == path) rethrow;
      return rootBundle.loadString(bare);
    }
  }

  /// The decoded Mushaf, or null until [instance] has finished loading.
  ///
  /// Lets a page build synchronously once the first load is done, so swiping
  /// never shows a placeholder again.
  static MadinaPageData? get cached => _loaded;

  /// Pages in this dataset, 604.
  int get pageCount => _pages.length;

  /// The raw line strings of a page, 1-based.
  List<String> rawLines(int pageNumber) {
    _checkRange(pageNumber);
    return _pages[pageNumber - 1];
  }

  /// A parsed page, cached in a small LRU. [pageNumber] is 1-based.
  MadinaPage page(int pageNumber) {
    _checkRange(pageNumber);
    final cached = _cache.remove(pageNumber);
    if (cached != null) {
      _cache[pageNumber] = cached; // refresh LRU position
      return cached;
    }

    final parsed = _parsePage(pageNumber);
    _cache[pageNumber] = parsed;
    if (_cache.length > _maxCachedPages) {
      _cache.remove(_cache.keys.first);
    }
    return parsed;
  }

  void _checkRange(int pageNumber) {
    if (pageNumber < 1 || pageNumber > _pages.length) {
      throw RangeError.range(pageNumber, 1, _pages.length, 'pageNumber');
    }
  }

  // ── Parsing ──────────────────────────────────────────────────────────────

  static List<_PageCheckpoint> _buildCheckpoints(List<List<String>> pages) {
    final checkpoints = <_PageCheckpoint>[];
    final cursor = _Cursor();
    for (final lines in pages) {
      checkpoints.add(cursor.checkpoint());
      for (final line in lines) {
        _advance(line, cursor);
      }
    }
    return checkpoints;
  }

  MadinaPage _parsePage(int pageNumber) {
    final cursor = _checkpoints[pageNumber - 1].toCursor();
    final lines = _pages[pageNumber - 1];

    final parsedLines = <MadinaLine>[];
    final segments = <MadinaAyahSegment>[];
    final segmentsByAyah = <int, List<MadinaAyahSegment>>{};
    final wordsByAyah = <int, List<MadinaWordSpan>>{};

    for (var index = 0; index < lines.length; index++) {
      final text = lines[index];
      if (_isSurahHeader(text)) {
        final surah = cursor.surah + 1;
        parsedLines.add(
          MadinaLine(
            text: text,
            kind: MadinaLineKind.surahHeader,
            surah: surah,
          ),
        );
        _advance(text, cursor);
        continue;
      }

      if (cursor.afterHeader && text == basmalaText) {
        parsedLines.add(
          MadinaLine(
            text: text,
            kind: MadinaLineKind.basmala,
            surah: cursor.surah,
          ),
        );
        _advance(text, cursor);
        continue;
      }

      final lineWords = <MadinaWordSpan>[];
      final lineMarks = <MadinaAyahMark>[];
      _scanTextLine(
        text,
        cursor,
        onWord: (start, end, surah, ayah, word) {
          final span = MadinaWordSpan(
            line: index,
            surah: surah,
            ayah: ayah,
            word: word,
            start: start,
            end: end,
          );
          lineWords.add(span);
          (wordsByAyah[MadinaPage._key(surah, ayah)] ??= <MadinaWordSpan>[])
              .add(span);
        },
        onMark: (start, end, ayah) {
          lineMarks.add(MadinaAyahMark(ayah: ayah, start: start, end: end));
        },
        onAyahRange: (surah, ayah, start, end) {
          final segment = MadinaAyahSegment(
            line: index,
            surah: surah,
            ayah: ayah,
            start: start,
            end: end,
          );
          segments.add(segment);
          (segmentsByAyah[MadinaPage._key(surah, ayah)] ??=
                  <MadinaAyahSegment>[])
              .add(segment);
        },
      );

      parsedLines.add(
        MadinaLine(
          text: text,
          kind: MadinaLineKind.ayah,
          surah: lineWords.isNotEmpty ? lineWords.first.surah : cursor.surah,
          words: lineWords,
          marks: lineMarks,
        ),
      );
    }

    return MadinaPage._(
      number: pageNumber,
      lines: parsedLines,
      segments: segments,
      segmentsByAyah: segmentsByAyah,
      wordsByAyah: wordsByAyah,
    );
  }

  // ── Token scanning ───────────────────────────────────────────────────────

  static bool _isSurahHeader(String line) => line.startsWith(surahHeaderPrefix);

  /// Walks one line, updating [cursor] only: no allocation, used to build the
  /// per-page starting state.
  static void _advance(String line, _Cursor cursor) {
    if (_isSurahHeader(line)) {
      cursor
        ..surah += 1
        ..ayah = 1
        ..word = 0
        ..afterHeader = true;
      return;
    }

    if (cursor.afterHeader && line == basmalaText) {
      cursor
        ..ayah = 1
        ..word = 0
        ..afterHeader = false;
      return;
    }

    cursor.afterHeader = false;
    var i = 0;
    while (i < line.length) {
      while (i < line.length && line.codeUnitAt(i) == 0x20) {
        i++;
      }
      if (i >= line.length) break;
      final start = i;
      while (i < line.length && line.codeUnitAt(i) != 0x20) {
        i++;
      }
      if (line.codeUnitAt(start) == ayahMark) {
        final number = _parseArabicNumber(line, start + 1, i);
        if (number > 0) {
          cursor
            ..ayah = number + 1
            ..word = 0;
        }
      } else {
        cursor.word += 1;
      }
    }
  }

  /// Full scan of a text line, reporting words, ayah-end rosettes and the
  /// contiguous per-ayah stretches that highlights are drawn from.
  static void _scanTextLine(
    String line,
    _Cursor cursor, {
    required void Function(int start, int end, int surah, int ayah, int word)
        onWord,
    required void Function(int start, int end, int ayah) onMark,
    required void Function(int surah, int ayah, int start, int end) onAyahRange,
  }) {
    var segmentStart = -1;
    var segmentEnd = -1;
    var segmentSurah = 0;
    var segmentAyah = 0;

    void closeSegment() {
      if (segmentStart >= 0 && segmentEnd > segmentStart) {
        onAyahRange(segmentSurah, segmentAyah, segmentStart, segmentEnd);
      }
      segmentStart = -1;
      segmentEnd = -1;
    }

    void extendSegment(int start, int end, int surah, int ayah) {
      if (segmentStart >= 0 &&
          segmentEnd == start &&
          segmentSurah == surah &&
          segmentAyah == ayah) {
        segmentEnd = end;
        return;
      }
      closeSegment();
      segmentStart = start;
      segmentEnd = end;
      segmentSurah = surah;
      segmentAyah = ayah;
    }

    var i = 0;
    while (i < line.length) {
      while (i < line.length && line.codeUnitAt(i) == 0x20) {
        i++;
      }
      if (i >= line.length) break;
      final start = i;
      while (i < line.length && line.codeUnitAt(i) != 0x20) {
        i++;
      }
      final end = i;

      if (line.codeUnitAt(start) == ayahMark) {
        final number = _parseArabicNumber(line, start + 1, end);
        if (number > 0) {
          onMark(start, end, number);
          extendSegment(start, end, cursor.surah, number);
          closeSegment();
          cursor
            ..ayah = number + 1
            ..word = 0;
          continue;
        }
      }

      cursor.word += 1;
      onWord(start, end, cursor.surah, cursor.ayah, cursor.word);
      extendSegment(start, end, cursor.surah, cursor.ayah);
    }

    closeSegment();
  }

  static int _parseArabicNumber(String text, int start, int end) {
    var value = 0;
    for (var i = start; i < end; i++) {
      final digit = text.codeUnitAt(i) - 0x0660; // ٠ .. ٩
      if (digit < 0 || digit > 9) return 0;
      value = value * 10 + digit;
    }
    return value;
  }
}

/// Running state while walking the Mushaf: which surah, which ayah, and how many
/// of that ayah's words have already been seen.
class _Cursor {
  int surah = 0;
  int ayah = 1;
  int word = 0;
  bool afterHeader = false;

  _PageCheckpoint checkpoint() =>
      _PageCheckpoint(surah, ayah, word, afterHeader);
}

@immutable
class _PageCheckpoint {
  final int surah;
  final int ayah;
  final int word;
  final bool afterHeader;

  const _PageCheckpoint(this.surah, this.ayah, this.word, this.afterHeader);

  _Cursor toCursor() => _Cursor()
    ..surah = surah
    ..ayah = ayah
    ..word = word
    ..afterHeader = afterHeader;
}
