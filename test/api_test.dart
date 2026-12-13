import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mushaf_khatt/justify.dart';
import 'package:mushaf_khatt/mushaf_khatt.dart';

/// Guards the public surface of the package: every exported symbol the README
/// promises must exist, be importable through the two barrels, and behave.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('package barrel', () {
    test('exposes both Digital Khatt print editions and their package assets',
        () {
      expect(MushafScript.values.length, 2);
      expect(MushafScript.fromId('modern_1421h'), MushafScript.modern1421h);
      expect(MushafScript.fromId('classic_1405h'), MushafScript.classic1405h);
      expect(MushafScript.fromId('nonsense'), MushafScript.classic1405h);

      for (final script in MushafScript.values) {
        expect(
          script.assetPath,
          startsWith('packages/mushaf_khatt/assets/'),
          reason: 'a host app resolves package assets under packages/<name>/',
        );
        expect(script.assetPath, endsWith('.otf'));
        expect(script.fontFamily, isNotEmpty);
        expect(script.label, isNotEmpty);
        expect(script.subtitle, isNotEmpty);
      }
      expect(DigitalKhattFontLoader.assetPath,
          MushafScript.classic1405h.assetPath);
      expect(
        DigitalKhattFontLoader.fontFamily,
        MushafScript.classic1405h.fontFamily,
      );
    });

    test('exposes the Madani page geometry constants', () {
      expect(MadinaPageData.totalPages, 604);
      expect(MadinaPageData.totalSurahs, 114);
      expect(MadinaPageData.totalAyahs, 6236);
      expect(MadinaPageData.ayahMark, 0x06DD);
      expect(MadinaPageData.surahHeaderPrefix, 'سُورَةُ');
      expect(MadinaPageData.assetPath, endsWith('madina_pages_v1.json'));
      expect(MadinaPageData.assetPath, startsWith('packages/mushaf_khatt/'));
      expect(MadinaPageData.basmalaText, isNotEmpty);

      expect(KhattPageMetrics.linesPerPage, 15);
      expect(KhattPageMetrics.openingLinesPerPage, 8);
      expect(KhattPageMetrics.fontSizeFor(720), greaterThan(0));
      expect(
        KhattPageMetrics.heightFor(720, lineCount: 15),
        closeTo(720 / KhattPageMetrics.pageAspectRatio, 0.001),
      );
      expect(MushafKhattPage.heightFor(720, 3), greaterThan(0));
    });

    test('highlight models compare by value', () {
      const ayah = KhattAyahHighlight(
        page: 3,
        surah: 2,
        ayah: 9,
        color: Color(0xFF1565C0),
      );
      expect(
        ayah,
        const KhattAyahHighlight(
          page: 3,
          surah: 2,
          ayah: 9,
          color: Color(0xFF1565C0),
        ),
      );
      expect(ayah.hashCode, isNot(0));
      expect(ayah.outlined, isFalse);

      const word = KhattWordHighlight(
        page: 3,
        surah: 2,
        ayah: 14,
        word: 3,
        color: Color(0xFFC62828),
        underline: true,
      );
      expect(
        word,
        const KhattWordHighlight(
          page: 3,
          surah: 2,
          ayah: 14,
          word: 3,
          color: Color(0xFFC62828),
          underline: true,
        ),
      );
      expect(word.outlined, isFalse);
      expect(word.underline, isTrue);
    });

    test('the controller answers before a page exists', () {
      final controller = MushafKhattPageController();
      expect(controller.layout, isNull);
      expect(controller.boundsForAyah(2, 9), isNull);
      expect(controller.boundsForWord(2, 9, 1), isNull);
    });

    test('loads the bundled page data from the package asset path', () async {
      final data = await MadinaPageData.instance();
      expect(data.pageCount, 604);
      expect(identical(await MadinaPageData.instance(), data), isTrue);
      expect(MadinaPageData.cached, same(data));
      expect(data.page(1).isOpeningPage, isTrue);
      expect(data.page(3).isOpeningPage, isFalse);
      expect(data.rawLines(1).length, 8);
      expect(data.rawLines(604).length, 15);
    });

    test('parses a standalone copy of the page document', () {
      final pages = List<List<String>>.generate(
        604,
        (index) => index == 0 ? <String>['سُورَةُ الفَاتِحَةِ'] : <String>[''],
      );
      final data = MadinaPageData.loadFromJsonString(
        jsonEncode({'v': 1, 'pages': pages}),
      );
      expect(data.pageCount, 604);
      expect(data.page(1).lines.single.kind, MadinaLineKind.surahHeader);
      expect(data.page(1).surahsWithHeader, [1]);
      expect(data.page(2).lines.single.words, isEmpty);
      expect(() => data.page(605), throwsRangeError);
      expect(() => MadinaPageData.loadFromJsonString('{"pages": []}'),
          throwsStateError);
    });

    test('registers both fonts lazily, never at cold start', () async {
      DigitalKhattFontLoader.resetForTesting();
      expect(
          DigitalKhattFontLoader.isLoaded(MushafScript.classic1405h), isFalse);
      expect(
          DigitalKhattFontLoader.isLoaded(MushafScript.modern1421h), isFalse);

      await DigitalKhattFontLoader.ensureLoaded(MushafScript.modern1421h);
      expect(DigitalKhattFontLoader.isLoaded(MushafScript.modern1421h), isTrue);
      expect(
          DigitalKhattFontLoader.isLoaded(MushafScript.classic1405h), isFalse);

      await DigitalKhattFontLoader.ensureLoaded(MushafScript.classic1405h);
      expect(
          DigitalKhattFontLoader.isLoaded(MushafScript.classic1405h), isTrue);
      expect(DigitalKhattFontLoader.isLoaded(), isTrue);
    });
  });

  group('justify barrel', () {
    test('exposes the engine, its types and its shaper contract', () {
      expect(kFontSize, 1000);
      expect(SpaceType.values.length, 2);
      expect(MushafLayoutType.values.first, MushafLayoutType.newMadinah);
      expect(AppliedResult.values.length, 4);
      expect(StretchType.values.first, StretchType.none);
      expect(bases.contains('ب'.codeUnitAt(0)), isTrue);
      expect(rightNoJoinLetters.contains('د'), isTrue);
      expect(dualJoinLetters.contains('ب'), isTrue);
      expect(finalAscendant.contains('ا'), isTrue);

      final info = analyzeLineForJust('بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ');
      expect(info.lineText, 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ');
      expect(info.wordInfos.where((w) => w.text.isNotEmpty).length, 3);
      expect(info.simpleSpaceIndexes.length, 2);
      expect(info.ayaSpaceIndexes, isEmpty);
      expect(info.features, isNull);
      expect(
        analyzeLineForJust('x', bism: true).features?.single.tag,
        'bism',
      );

      final feature = const HbFeature(tag: 'cv01', value: 1, start: 0, end: -1);
      expect(feature.tag, 'cv01');
      expect(kFontSize, greaterThan(0));
    });

    test('a Flutter shaper justifies a real line to the column width',
        () async {
      await DigitalKhattFontLoader.ensureLoaded();
      final shaper = FlutterTextPainterShaper();
      expect(shaper.unitsPerEm, 1000);
      expect(shaper.fontMetrics.ascender, 1500);
      expect(shaper.fontMetrics.descender, -700);
      expect(shaper.measure(' ', const []), greaterThan(0));
      expect(shaper.hasTatweel, isFalse);
      expect(shaper.shape('ب', const []), isEmpty);

      final info = analyzeLineForJust('بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ');
      final result = justifyLine(info, shaper, 0.02, 100.0);
      expect(result.fontFeatures, isNotEmpty);
      expect(result.simpleSpacing, greaterThanOrEqualTo(0));

      final span = buildJustifiedTextSpan(
        info.lineText,
        const TextStyle(fontSize: 10),
        const [HbFeature(tag: 'cv01', value: 1, start: 0, end: 3)],
      );
      expect(span.children, isNotNull);
      expect(span.children!.length, 2);
    });
  });
}
