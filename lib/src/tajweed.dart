import 'package:flutter/widgets.dart';

import 'madina_page_data.dart';

/// A Tajweed pronunciation rule highlighted by [TajweedClassifier].
///
/// The eight categories follow the classic Dar Al-Ma'rifah printed Tajweed
/// Mushaf convention as implemented by Digital Khatt's MIT-licensed
/// `tajweed.service.ts`.
enum TajweedRule {
  /// Ghunnah (nasalisation), Ikhfā', Idghām with ghunnah, and Iqlāb.
  ghunnah,

  /// Qalqalah (echoing bounce on `ق ط ب ج د` with sukūn or at a stop).
  qalqalah,

  /// Tafkhīm (heavy pronunciation: `خص ضغط قظ`, heavy `ر`, and heavy `ل` in
  /// `الله`).
  tafkhim,

  /// Silent or fully assimilated letters (`۟`, mid-word `ٱ`, solar `ل`,
  /// complete idghām).
  silent,

  /// 2-count small madd (dagger alif, small waw/yeh).
  maddNormal,

  /// 2/4/6-count permissible madd (`madd 'ārid` at a stop).
  maddPermissible,

  /// 4–5-count obligatory/connected or disconnected madd (`madd wājib`/`jā'iz`).
  maddObligatory,

  /// 6-count necessary madd (`madd lāzim`, including muqatta'āt letters).
  maddNecessary,
}

/// Colour table mapping every [TajweedRule] to a glyph ink [Color].
///
/// Use [TajweedPalette.light] on white or warm paper pages,
/// [TajweedPalette.dark] on dark pages, or [TajweedPalette.forInk] to pick
/// automatically from the page's body ink colour.
@immutable
class TajweedPalette {
  /// Colour for [TajweedRule.ghunnah] (Ghunnah, Ikhfā', Iqlāb).
  final Color ghunnah;

  /// Colour for [TajweedRule.qalqalah] (Qalqalah).
  final Color qalqalah;

  /// Colour for [TajweedRule.tafkhim] (Tafkhīm / heavy letters).
  final Color tafkhim;

  /// Colour for [TajweedRule.silent] (silent / unpronounced letters).
  final Color silent;

  /// Colour for [TajweedRule.maddNormal] (2-count small madd).
  final Color maddNormal;

  /// Colour for [TajweedRule.maddPermissible] (2/4/6-count madd).
  final Color maddPermissible;

  /// Colour for [TajweedRule.maddObligatory] (4–5-count madd).
  final Color maddObligatory;

  /// Colour for [TajweedRule.maddNecessary] (6-count madd lāzim).
  final Color maddNecessary;

  /// Creates a custom Tajweed colour palette.
  const TajweedPalette({
    required this.ghunnah,
    required this.qalqalah,
    required this.tafkhim,
    required this.silent,
    required this.maddNormal,
    required this.maddPermissible,
    required this.maddObligatory,
    required this.maddNecessary,
  });

  /// Classic Dar Al-Ma'rifah / Digital Khatt palette for light & sepia paper.
  static const TajweedPalette light = TajweedPalette(
    ghunnah: Color(0xFF00A650),
    qalqalah: Color(0xFF00ADEF),
    tafkhim: Color(0xFF006694),
    silent: Color(0xFF9C9A9B),
    maddNormal: Color(0xFFC38A08),
    maddPermissible: Color(0xFFF47216),
    maddObligatory: Color(0xFFEC008C),
    maddNecessary: Color(0xFF8C0000),
  );

  /// High-contrast variant of [light] tuned for dark backgrounds.
  static const TajweedPalette dark = TajweedPalette(
    ghunnah: Color(0xFF34D375),
    qalqalah: Color(0xFF38C6FF),
    tafkhim: Color(0xFF56B4E9),
    silent: Color(0xFF7A7A80),
    maddNormal: Color(0xFFE8B931),
    maddPermissible: Color(0xFFFF9838),
    maddObligatory: Color(0xFFFF5CA8),
    maddNecessary: Color(0xFFEF5350),
  );

  /// Picks [dark] when [inkColor] is bright (dark-mode reader) and [light]
  /// otherwise.
  static TajweedPalette forInk(Color inkColor) =>
      inkColor.computeLuminance() > 0.5 ? dark : light;

  /// Resolves the ink colour for [rule].
  Color colorFor(TajweedRule rule) => switch (rule) {
        TajweedRule.ghunnah => ghunnah,
        TajweedRule.qalqalah => qalqalah,
        TajweedRule.tafkhim => tafkhim,
        TajweedRule.silent => silent,
        TajweedRule.maddNormal => maddNormal,
        TajweedRule.maddPermissible => maddPermissible,
        TajweedRule.maddObligatory => maddObligatory,
        TajweedRule.maddNecessary => maddNecessary,
      };

  /// Returns a copy of this palette with selected colours overridden.
  TajweedPalette copyWith({
    Color? ghunnah,
    Color? qalqalah,
    Color? tafkhim,
    Color? silent,
    Color? maddNormal,
    Color? maddPermissible,
    Color? maddObligatory,
    Color? maddNecessary,
  }) {
    return TajweedPalette(
      ghunnah: ghunnah ?? this.ghunnah,
      qalqalah: qalqalah ?? this.qalqalah,
      tafkhim: tafkhim ?? this.tafkhim,
      silent: silent ?? this.silent,
      maddNormal: maddNormal ?? this.maddNormal,
      maddPermissible: maddPermissible ?? this.maddPermissible,
      maddObligatory: maddObligatory ?? this.maddObligatory,
      maddNecessary: maddNecessary ?? this.maddNecessary,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is TajweedPalette &&
      other.ghunnah == ghunnah &&
      other.qalqalah == qalqalah &&
      other.tafkhim == tafkhim &&
      other.silent == silent &&
      other.maddNormal == maddNormal &&
      other.maddPermissible == maddPermissible &&
      other.maddObligatory == maddObligatory &&
      other.maddNecessary == maddNecessary;

  @override
  int get hashCode => Object.hash(
        ghunnah,
        qalqalah,
        tafkhim,
        silent,
        maddNormal,
        maddPermissible,
        maddObligatory,
        maddNecessary,
      );
}

/// Rule-based Tajweed classifier for Madani Uthmani Quranic text.
///
/// Ported from Digital Khatt's MIT-licensed `tajweed.service.ts`. Every rule is
/// derived directly from the Uthmani Unicode orthography already present in
/// `madina_pages_v1.json` — zero extra data files are required.
///
/// Page classifications are cached by 1-based page number so repeated layouts
/// (e.g. toggling themes or swiping back) incur no regex work.
class TajweedClassifier {
  TajweedClassifier._();

  static final Map<int, List<Map<int, TajweedRule>>> _pageCache = {};

  static const String _rightNoJoinLetters = 'ادذرزوؤأٱإءة';
  static const String _dualJoinLetters = 'بتثجحخسشصضطظعغفقكلمنهيئى';
  static const String _bases = _rightNoJoinLetters + _dualJoinLetters;
  static const String _ikhfaaLetters = 'صذثكجشقسدطزفتضظ';

  static const String _fathatan = '\u064B';
  static const String _dammatan = '\u064C';
  static const String _kasratan = '\u064D';
  static const String _fatha = '\u064E';
  static const String _damma = '\u064F';
  static const String _kasra = '\u0650';
  static const String _shadda = '\u0651';
  static const String _sukuns = '\u0652\u06E1';
  static const String _openFathatan = '\u08F0';
  static const String _openDammatan = '\u08F1';
  static const String _openKasratan = '\u08F2';
  static const String _tanween = _fathatan + _dammatan + _kasratan;
  static const String _openTanween =
      _openFathatan + _openDammatan + _openKasratan;
  static const String _allTanween = _tanween + _openTanween;
  static const String _fdk = _fatha + _damma + _kasra;
  static const String _fdkt = _fdk + _allTanween;
  static const String _harakat = _fdkt + _sukuns + _shadda;

  static const String _prefereWaslIndoPak = '\u08D5\u0617\u08D7';
  static const String _mandatoryWaqfIndoPak = '\u08DE\u08DF\u08DD\u08DB';
  static const String _prefereWaqfIndoPak = '\u0615\u08D6';
  static const String _takhallus = '\u0614';
  static const String _disputedEndOfAyah = '\u08E2';

  static const String _prefereWasl = '\u06D6$_prefereWaslIndoPak';
  static const String _prefereWaqf = '\u06D7$_prefereWaqfIndoPak';
  static const String _mandatoryWaqf = '\u06D8$_mandatoryWaqfIndoPak';
  static const String _forbiddenWaqf = '\u06D9';
  static const String _permissibleWaqf = '\u06DA';
  static const String _waqfInOneOfTwo = '\u06DB';

  static const String _waqfMarks = _prefereWasl +
      _prefereWaqf +
      _mandatoryWaqf +
      _forbiddenWaqf +
      _permissibleWaqf +
      _waqfInOneOfTwo +
      _disputedEndOfAyah;

  static const String _maddah = '\u0653';
  static const String _maddaWaajib = '\u089C';
  static const String _maddClass = '[$_maddah$_maddaWaajib]';
  static const String _ziaditHarf = '\u06DF';
  static const String _ziaditHarfWasl = '\u06E0';
  static const String _meemIqlab = '\u06E2';
  static const String _lowMeemIqlab = '\u06ED';
  static const String _daggerAlef = '\u0670';
  static const String _smallWaw = '\u06E5';
  static const String _smallYeh = '\u06E6';
  static const String _invertedDamma = '\u0657';
  static const String _subAlef = '\u0656';
  static const String _smallMadd =
      _daggerAlef + _smallWaw + _smallYeh + _invertedDamma + _subAlef;
  static const String _smallHighYeh = '\u06E7';
  static const String _smallHighWaw = '\u08F3';
  static const String _highCircle = '\u06EC';
  static const String _lowCircle = '\u065C';
  static const String _hamzaAbove = '\u0654';
  static const String _hamzaBelow = '\u0655';
  static const String _smallHighSeen = '\u06DC';
  static const String _smallLowSeen = '\u06E3';
  static const String _smallHighNoon = '\u06E8';
  static const String _cgi = '\u034F';

  static const String _marks = _harakat +
      _waqfMarks +
      _maddah +
      _maddaWaajib +
      _ziaditHarf +
      _ziaditHarfWasl +
      _meemIqlab +
      _lowMeemIqlab +
      _smallMadd +
      _smallHighYeh +
      _smallHighWaw +
      _highCircle +
      _lowCircle +
      _hamzaAbove +
      _hamzaBelow +
      _smallHighSeen +
      _smallLowSeen +
      _smallHighNoon +
      _cgi +
      _takhallus;

  static const String _ayaCond = r'\s?[۩]?\s?۝';
  static const String _waqfCond =
      '(?:$_ayaCond|[$_prefereWasl$_prefereWaqf$_mandatoryWaqf$_permissibleWaqf]|\$)';
  static const String _endWordCond = r'(?:\s|$)';
  static const String _endMarksCondOpt =
      '(?:[$_waqfMarks$_takhallus$_disputedEndOfAyah]*)';

  static const String _elevationChars = 'طقصخغضظ';
  static const String _digits = '٠١٢٣٤٥٦٧٨٩';

  static final String _loweringChars = () {
    final buf = StringBuffer();
    for (var i = 0; i < _bases.length; i++) {
      final ch = _bases[i];
      if (!_elevationChars.contains(ch)) buf.write(ch);
    }
    return buf.toString();
  }();

  static const String _beforeAyaCond = '[$_digits۞][$_waqfMarks]?\\s';

  static const String _lamlamhehOfAllahSwtSeq =
      '\u0644[$_marks]*ل[$_marks]*ه[$_marks]*$_endWordCond';

  static final RegExp _tafkhimRe = _buildTafkhimRe();
  static final RegExp _othersRe = _buildOthersRe();

  static RegExp _buildTafkhimRe() {
    const kasras = _kasra + _kasratan + _openKasratan;
    final p = StringBuffer()
      // Qalqalah
      ..write('(?<kalkala1>[طقدجب][$_sukuns])')
      ..write('|(?<kalkala2>[طقدجب]$_shadda?)(?=[$_marks]*$_waqfCond)')
      // Tafkhim (elevation letters)
      ..write('|(?<tafkhim1>[$_elevationChars]$_shadda?[$_fdk$_sukuns]?)')
      // Tafkhim Reh after Hamzat wasl
      ..write(r'|(?<=\sا' '$_kasra)(?<tafkhim_reh1>ر[$_sukuns])')
      // Tafkhim / Tarqiq Reh at waqf
      ..write(
        '|(?<=$_kasra|$_kasra[$_loweringChars][$_sukuns]|[ي][$_sukuns]?|\u0650\u0637\u0652)ر(?<tafkhim2>[$_marks]*)(?<tafkhim2_1>$_waqfCond)',
      )
      ..write(
        '|(?<tafkhim3>ر)(?<tafkhim4>[$_marks]*)(?<tafkhim4_1>$_waqfCond)',
      )
      // Tarqiq / Tafkhim Reh in wasl
      ..write('|ر(?=$_shadda?[$kasras])')
      ..write('|(?<=$_kasra)ر[$_sukuns](?![$_elevationChars]$_fatha)')
      ..write('|(?<tafkhim5>ر[$_fdk$_sukuns$_shadda]*)')
      // Allah Tafkhim lam
      ..write(
        '|(?<=^|[$_fatha$_damma$_mandatoryWaqf$_prefereWaqf$_permissibleWaqf$_prefereWasl](?:[$_forbiddenWaqf]|ا$_ziaditHarf)?[ياى]?\\s?|$_beforeAyaCond|وا[$_ziaditHarf]?\\s|$_takhallus\\s|\u0670\u089C)(?<tafkhim6_pre>(?:[ٱ]|\u0627\u034f?\u0653|\u0627\u064E?)ل)(?<tafkhim6>ل[$_marks]*)ه[$_marks]*م?[$_marks]*$_endWordCond',
      )
      ..write(
        '|(?<tafkhim6_2_pre>\u0627\u0670\u089Cل)(?<tafkhim6_2>ل[$_marks]*)ه[$_marks]*م?[$_marks]*$_endWordCond',
      )
      // Never pronounced
      ..write('|(?<gray3>[$_bases][$_ziaditHarf])')
      ..write(
        '|(?<=[و][$_sukuns]?$_maddClass?|[و]$_cgi?\u0654$_cgi?[$_damma$_dammatan]|[و][$_damma]|[$_damma$_sukuns][و][$_fatha])(?<gray3_indopak_1>[ا])(?=$_endMarksCondOpt(?:$_endWordCond|(?:$_ayaCond)))',
      )
      ..write(
        '|(?<=[$_kasra])(?<gray3_indopak_2>[ا])(?=[$_bases])(?!$_lamlamhehOfAllahSwtSeq)',
      );

    return RegExp(p.toString(), unicode: true);
  }

  static RegExp _buildOthersRe() {
    const madJaizAssert =
        '(?=[و\u0649]?[$_bases][$_harakat][$_marks]?$_waqfCond|\u0647\u0650\u06DB)(?!ا[$_ziaditHarf])';

    final p = StringBuffer()
      // Silent letters (gray)
      ..write(
        '(?<=[$_bases][$_marks]*)(?<gray1>ٱ)(?!$_lamlamhehOfAllahSwtSeq)',
      )
      ..write(
        '|(?<=[اٱ])(?<gray2>ل(?![$_marks]*ل[$_marks]*ه[$_marks]*$_endWordCond))(?=[$_bases])',
      )
      ..write(
        '|(?<gray4>[و])(?=$_daggerAlef)|(?<gray4_1>[ى])(?=$_daggerAlef[$_bases])',
      )
      ..write(
        '|(?<=$_maddClass)(?<gray7>[وي])(?=$_cgi?$_hamzaAbove$_cgi?[$_marks]*(?:ا[$_ziaditHarf]?)?$_endWordCond)',
      )
      ..write('|(?<=$_maddClass)(?<gray8>ل)(?=\u0630\u0651)')
      // Tanween / Noon / Meem rules
      ..write('|(?<tanween1>ن$_meemIqlab$_cgi?[$_sukuns]?)')
      ..write(
        '|(?<!$_beforeAyaCond|^)(?<tanween2>[من]$_shadda(?:[$_fdkt]|(?=$_daggerAlef)))(?!$_maddaWaajib)',
      )
      ..write(
        '|(?<tanween3>[$_meemIqlab$_lowMeemIqlab])(?=(?:ا[$_ziaditHarf]?)?(?<tanween3_a>$_ayaCond)?)',
      )
      ..write(r'|(?<tanween4>م[' '$_sukuns]?)(?=\\sب)')
      ..write('|(?<tanween5>ن[$_bases])')
      // Noon sakinah & tanween: Idgham w/ ghunnah, without ghunnah, Ikhfaa
      ..write(
        '|(?<tanween6>[ن$_openTanween$_tanween][$_sukuns]?)(?<tanween6_mid>[$_bases]?\u06DF?$_endMarksCondOpt\\s)(?<tanween7>[ينمو](?:[$_shadda]?[$_fdkt]|[$_shadda](?=$_daggerAlef)))',
      )
      ..write(
        '|(?<tanween8>[ن$_openTanween$_tanween][$_sukuns]?)[$_bases]?$_endMarksCondOpt\\s?[لر][$_shadda]',
      )
      ..write(
        '|(?<tanween9>[$_openTanween$_tanween][$_sukuns]?)[$_bases]?$_endMarksCondOpt\\s?[$_ikhfaaLetters]',
      )
      ..write(
        '|(?<tanween9_noon>[ن][$_sukuns]?)[$_bases]?\\s?[$_ikhfaaLetters]',
      )
      // Complete Idgham
      ..write(
        '|(?<=[$_fdk])(?<gray6>[$_bases])(?<gray6_sukuns>[$_sukuns]?)(?=\\s?(?<gray6_1>[$_bases]$_shadda))',
      )
      ..write('|(?<tanween10>ـۨ[$_sukuns]?)')
      // Madd rules
      ..write(
        '|(?<!\\s|^)(?<madd5>(?:[يو$_daggerAlef$_subAlef][$_sukuns]?|[ا]))$madJaizAssert',
      )
      ..write(
        '|(?<madd4_1>[ى]$_daggerAlef$_maddClass)$_endWordCond(?=(?<madd4_1_aya>$_ayaCond)?)',
      )
      ..write(
        '|(?<madd4_4>$_daggerAlef$_maddClass)[ي][\u06D9]?$_endWordCond(?=(?<madd4_4_aya>$_ayaCond)?)',
      )
      ..write('|(?<=[ى])$_daggerAlef[$_waqfMarks]?$_endWordCond')
      ..write(
        '|(?<madd1>[او$_smallMadd]$_cgi?[$_sukuns]?$_maddClass)(?=[$_bases][$_shadda$_sukuns]|[$_bases][$_bases])(?!وا)',
      )
      ..write(
        '|(?<madd4_2>[اويى$_smallMadd]$_cgi?[$_sukuns]?$_maddClass)(?=(?:ا[$_ziaditHarf])?(?<madd4_2_a>$_waqfCond)?)',
      )
      ..write('|(?<madd5_1>ـ[$_smallHighYeh])$madJaizAssert')
      ..write('|(?<madd2_1>ـ[$_smallHighYeh])(?![$_harakat])')
      ..write(
        '|(?<madd2>[$_smallMadd])(?!$_cgi?$_hamzaAbove|[$_fdkt]|$_ayaCond)',
      )
      ..write('|[او$_smallMadd]$_cgi?[$_sukuns]?$_maddClass$_ayaCond')
      ..write('|(?<madd3>[نكعصلمسق][$_shadda]?[$_fatha]?$_maddClass)')
      ..write('|(?<madd4_3>ࣳٓ)');

    return RegExp(p.toString(), unicode: true);
  }

  /// Classifies every character on [page], returning one map of
  /// `UTF-16 index -> TajweedRule` per line in [MadinaPage.lines].
  ///
  /// Lines are joined before scanning so rules spanning a line break (such as
  /// tanween at the end of a line followed by an idghām/ikhfā' letter on the
  /// next line) are caught accurately. Results are cached per page number.
  static List<Map<int, TajweedRule>> classifyPage(MadinaPage page) {
    return _pageCache.putIfAbsent(
        page.number, () => _classifyPageUncached(page));
  }

  /// Clears the cached page classifications (useful in tests).
  static void clearCache() => _pageCache.clear();

  /// Classifies a standalone Uthmani string into `UTF-16 index -> TajweedRule`.
  static Map<int, TajweedRule> classifyText(String text) {
    final result = <int, TajweedRule>{};
    _applyForText(
      text,
      (pos, rule) {
        if (pos < 0 || pos >= text.length) return;
        if (rule == null) {
          result.remove(pos);
        } else {
          result[pos] = rule;
        }
      },
      () {},
    );
    return result;
  }

  static List<Map<int, TajweedRule>> _classifyPageUncached(MadinaPage page) {
    final result = List<Map<int, TajweedRule>>.generate(
      page.lines.length,
      (_) => <int, TajweedRule>{},
    );
    final segments = <_LineSegment>[];
    final joined = StringBuffer();
    var cursor = 0;

    for (var lineIndex = 0; lineIndex < page.lines.length; lineIndex++) {
      final line = page.lines[lineIndex];
      if (line.kind == MadinaLineKind.surahHeader) continue;
      final lineText = line.text;
      final separator = line.kind == MadinaLineKind.basmala ? ' ۝ ' : ' ';
      joined
        ..write(lineText)
        ..write(separator);
      segments.add(_LineSegment(lineIndex, cursor, cursor + lineText.length));
      cursor += lineText.length + separator.length;
    }

    var segIdx = 0;

    void setTag(int pos, TajweedRule? rule) {
      while (segIdx < segments.length) {
        final seg = segments[segIdx];
        if (pos >= seg.start) {
          if (pos < seg.end) {
            final localPos = pos - seg.start;
            if (rule == null) {
              result[seg.lineIndex].remove(localPos);
            } else {
              result[seg.lineIndex][localPos] = rule;
            }
            return;
          } else {
            segIdx++;
          }
        } else {
          return;
        }
      }
    }

    _applyForText(joined.toString(), setTag, () => segIdx = 0);
    return result;
  }

  static void _applyForText(
    String text,
    void Function(int pos, TajweedRule? rule) setTajweed,
    void Function() resetIndex,
  ) {
    // Pass 1: Qalqalah, Tafkhim, and never-pronounced silent letters.
    for (final match in _tafkhimRe.allMatches(text)) {
      if (match.namedGroup('tafkhim_reh1') != null) {
        final firstPos = match.start;
        setTajweed(firstPos, TajweedRule.tafkhim);
        setTajweed(firstPos + 1, TajweedRule.tafkhim);
      } else if ((match.namedGroup('tafkhim1') ?? match.namedGroup('tafkhim5'))
          case final g?) {
        for (var pos = match.start; pos < match.start + g.length; pos++) {
          setTajweed(pos, TajweedRule.tafkhim);
        }
      } else if (match.namedGroup('tafkhim6') case final g?) {
        final pre = match.namedGroup('tafkhim6_pre')!;
        final start = match.start + pre.length;
        for (var pos = start; pos < start + g.length; pos++) {
          setTajweed(pos, TajweedRule.tafkhim);
        }
      } else if (match.namedGroup('tafkhim6_2') case final g?) {
        final pre = match.namedGroup('tafkhim6_2_pre')!;
        final start = match.start + pre.length;
        for (var pos = start; pos < start + g.length; pos++) {
          setTajweed(pos, TajweedRule.tafkhim);
        }
      } else if (match.namedGroup('tafkhim2') case final g?) {
        final firstPos = match.start + 1;
        final endPos = firstPos + g.length;
        final char = firstPos < text.length ? text[firstPos] : '';
        final endChar = endPos < text.length ? text[endPos] : '';
        if (endChar != ' ') {
          if (char == _fatha || char == _damma) {
            setTajweed(firstPos, TajweedRule.tafkhim);
          }
        }
      } else if (match.namedGroup('tafkhim3') != null) {
        setTajweed(match.start, TajweedRule.tafkhim);
        final g4 = match.namedGroup('tafkhim4');
        if (g4 != null) {
          final start4 = match.start + 1;
          final end4 = start4 + g4.length;
          final char = start4 < text.length ? text[start4] : '';
          final endChar = end4 < text.length ? text[end4] : '';
          if (endChar != ' ') {
            if (char == _fatha || char == _damma || _sukuns.contains(char)) {
              setTajweed(start4, TajweedRule.tafkhim);
            } else if (char == _shadda) {
              setTajweed(start4, TajweedRule.tafkhim);
              final nextIndex = start4 + 1;
              if (nextIndex < end4) {
                final nextChar = text[nextIndex];
                if (nextChar == _fatha || nextChar == _damma) {
                  setTajweed(nextIndex, TajweedRule.tafkhim);
                }
              }
            }
          } else {
            if (_sukuns.contains(char) || char == _shadda) {
              setTajweed(start4, TajweedRule.tafkhim);
            }
          }
        }
      } else if (match.namedGroup('kalkala1') != null) {
        final firstPos = match.start;
        setTajweed(firstPos, TajweedRule.qalqalah);
        setTajweed(firstPos + 1, TajweedRule.qalqalah);
      } else if (match.namedGroup('kalkala2') case final g?) {
        final firstPos = match.start;
        setTajweed(firstPos, TajweedRule.qalqalah);
        if (g.length > 1) {
          setTajweed(firstPos + 1, TajweedRule.qalqalah);
        }
      } else if (match.namedGroup('gray3') != null) {
        final firstPos = match.start;
        setTajweed(firstPos, TajweedRule.silent);
        setTajweed(firstPos + 1, TajweedRule.silent);
      } else if (match.namedGroup('gray3_indopak_1') != null ||
          match.namedGroup('gray3_indopak_2') != null) {
        setTajweed(match.start, TajweedRule.silent);
      }
    }

    resetIndex();

    // Pass 2: Silent letters, Ghunnah/Idgham/Ikhfaa/Iqlab, and Madd.
    // Manual scan index is required because `tanween2` occasionally steps back
    // one code unit when a shaddah-noon/meem carries tanween so the tanween
    // rule can still match on the next iteration.
    var searchStart = 0;
    while (searchStart <= text.length) {
      final matches = _othersRe.allMatches(text, searchStart).iterator;
      if (!matches.moveNext()) break;
      final match = matches.current;
      var nextStart = match.end;
      if (nextStart == match.start) nextStart++;

      if (match.namedGroup('tanween1') case final g?) {
        var pos = match.start;
        final end = pos + g.length;
        setTajweed(pos++, TajweedRule.silent);
        while (pos < end) {
          setTajweed(pos++, TajweedRule.ghunnah);
        }
      } else if (match.namedGroup('tanween2') case final g?) {
        final firstPos = match.start;
        setTajweed(firstPos, TajweedRule.ghunnah);
        setTajweed(firstPos + 1, TajweedRule.ghunnah);
        if (g.length > 2 && _allTanween.contains(g[2])) {
          nextStart = match.end - 1;
        } else {
          setTajweed(firstPos + 2, TajweedRule.ghunnah);
        }
      } else if (match.namedGroup('tanween3') != null) {
        if (match.namedGroup('tanween3_a') == null) {
          setTajweed(match.start, TajweedRule.ghunnah);
        }
      } else if (match.namedGroup('tanween4') case final g?) {
        final firstPos = match.start;
        setTajweed(firstPos, TajweedRule.ghunnah);
        if (g.length > 1) {
          setTajweed(firstPos + 1, TajweedRule.ghunnah);
        }
      } else if (match.namedGroup('tanween5') != null) {
        setTajweed(match.start, TajweedRule.ghunnah);
      } else if (match.namedGroup('tanween6') case final g?) {
        final mid = match.namedGroup('tanween6_mid')!;
        final g7 = match.namedGroup('tanween7')!;
        if (g[0] != 'ن' || g7[0] != 'ن') {
          final firstPos = match.start;
          setTajweed(firstPos, TajweedRule.silent);
          if (g.length > 1) {
            setTajweed(firstPos + 1, TajweedRule.silent);
          }
        }
        final greenPos = match.start + g.length + mid.length;
        setTajweed(greenPos, TajweedRule.ghunnah);
        setTajweed(greenPos + 1, TajweedRule.ghunnah);
        if (g7.length > 2) {
          setTajweed(greenPos + 2, TajweedRule.ghunnah);
        }
      } else if (match.namedGroup('tanween8') case final g?) {
        final firstPos = match.start;
        setTajweed(firstPos, TajweedRule.silent);
        if (g.length > 1) {
          setTajweed(firstPos + 1, TajweedRule.silent);
        }
      } else if ((match.namedGroup('tanween9') ??
              match.namedGroup('tanween9_noon'))
          case final g?) {
        final firstPos = match.start;
        setTajweed(firstPos, TajweedRule.ghunnah);
        if (g.length > 1) {
          setTajweed(firstPos + 1, TajweedRule.ghunnah);
        }
      } else if (match.namedGroup('tanween10') case final g?) {
        final firstPos = match.start;
        setTajweed(firstPos, TajweedRule.ghunnah);
        setTajweed(firstPos + 1, TajweedRule.ghunnah);
        if (g.length > 2) {
          setTajweed(firstPos + 2, TajweedRule.ghunnah);
        }
      } else if (match.namedGroup('gray1') != null ||
          match.namedGroup('gray2') != null ||
          match.namedGroup('gray4') != null ||
          match.namedGroup('gray4_1') != null ||
          match.namedGroup('gray7') != null ||
          match.namedGroup('gray8') != null) {
        setTajweed(match.start, TajweedRule.silent);
      } else if (match.namedGroup('gray6') case final g?) {
        final sukunsMatch = match.namedGroup('gray6_sukuns') ?? '';
        final nextLetter = match.namedGroup('gray6_1')!;
        final firstPos = match.start;
        if (sukunsMatch.isNotEmpty) {
          if (g[0] != nextLetter[0]) {
            final rule = g[0] != 'ط' ? TajweedRule.silent : TajweedRule.tafkhim;
            setTajweed(firstPos, rule);
            setTajweed(firstPos + 1, rule);
          } else {
            setTajweed(firstPos, null);
            setTajweed(firstPos + 1, null);
          }
        } else {
          // Madinah: don't gray identical letters except ي + ي (68:6).
          if (g[0] != nextLetter[0] || (g[0] == 'ي' && nextLetter[0] == 'ي')) {
            setTajweed(firstPos, TajweedRule.silent);
          }
        }
      } else if (match.namedGroup('madd1') case final g?) {
        final firstPos = match.start;
        setTajweed(firstPos, TajweedRule.maddNecessary);
        setTajweed(firstPos + 1, TajweedRule.maddNecessary);
        if (g.length > 2) {
          setTajweed(firstPos + 2, TajweedRule.maddNecessary);
        }
      } else if (match.namedGroup('madd2') != null) {
        setTajweed(match.start, TajweedRule.maddNormal);
      } else if (match.namedGroup('madd2_1') != null) {
        final firstPos = match.start;
        setTajweed(firstPos, TajweedRule.maddNormal);
        setTajweed(firstPos + 1, TajweedRule.maddNormal);
      } else if (match.namedGroup('madd5_1') != null) {
        final firstPos = match.start;
        setTajweed(firstPos, TajweedRule.maddPermissible);
        setTajweed(firstPos + 1, TajweedRule.maddPermissible);
      } else if (match.namedGroup('madd3') case final g?) {
        for (var pos = match.start; pos < match.start + g.length; pos++) {
          setTajweed(pos, TajweedRule.maddNecessary);
        }
      } else if (match.namedGroup('madd4_1') case final g?) {
        if (match.namedGroup('madd4_1_aya') == null) {
          final firstPos = match.start;
          setTajweed(firstPos, TajweedRule.maddObligatory);
          setTajweed(firstPos + 1, TajweedRule.maddObligatory);
          if (g.length > 2) {
            setTajweed(firstPos + 2, TajweedRule.maddObligatory);
          }
        }
      } else if (match.namedGroup('madd4_4') != null) {
        if (match.namedGroup('madd4_4_aya') == null) {
          final firstPos = match.start;
          setTajweed(firstPos, TajweedRule.maddObligatory);
          setTajweed(firstPos + 1, TajweedRule.maddObligatory);
          setTajweed(firstPos + 2, TajweedRule.maddObligatory);
        }
      } else if (match.namedGroup('madd4_2') case final g?) {
        final firstPos = match.start;
        final waqfMatch = match.namedGroup('madd4_2_a');
        if (waqfMatch != null && waqfMatch.endsWith('۝')) {
          searchStart = nextStart;
          continue;
        }
        final firstChar = g[0];
        if (waqfMatch == null ||
            firstChar == _smallYeh ||
            firstChar == _smallWaw ||
            firstChar == _invertedDamma ||
            firstChar == _subAlef) {
          setTajweed(firstPos, TajweedRule.maddObligatory);
        }
        setTajweed(firstPos + 1, TajweedRule.maddObligatory);
        if (g.length > 2) {
          setTajweed(firstPos + 2, TajweedRule.maddObligatory);
        }
      } else if (match.namedGroup('madd5') case final g?) {
        final firstPos = match.start;
        setTajweed(firstPos, TajweedRule.maddPermissible);
        if (g.length > 1) {
          setTajweed(firstPos + 1, TajweedRule.maddPermissible);
        }
      } else if (match.namedGroup('madd4_3') != null) {
        final firstPos = match.start;
        setTajweed(firstPos, TajweedRule.maddObligatory);
        setTajweed(firstPos + 1, TajweedRule.maddObligatory);
      }

      searchStart = nextStart;
    }
  }
}

class _LineSegment {
  final int lineIndex;
  final int start;
  final int end;

  const _LineSegment(this.lineIndex, this.start, this.end);
}
