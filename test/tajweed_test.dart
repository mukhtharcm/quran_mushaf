import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mushaf/quran_mushaf.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MadinaPageData data;
  late FlutterTextPainterShaper shaper;
  late double spaceWidth;

  setUpAll(() async {
    await DigitalKhattFontLoader.ensureLoaded();
    data = await MadinaPageData.instance();
    shaper = FlutterTextPainterShaper();
    spaceWidth = shaper.measure(' ', const []).toDouble();
  });

  group('TajweedClassifier', () {
    test('detects all 8 rules on Page 2 (Al-Baqarah 1-5)', () {
      TajweedClassifier.clearCache();
      final page2 = data.page(2);
      final tags = TajweedClassifier.classifyPage(page2);
      expect(tags.length, page2.lines.length);
      // Surah header line is never classified.
      expect(tags[0], isEmpty);

      final counts = <TajweedRule, int>{};
      for (final line in tags) {
        for (final rule in line.values) {
          counts[rule] = (counts[rule] ?? 0) + 1;
        }
      }

      // Page 2 exercises every single one of the 8 Tajweed categories.
      for (final rule in TajweedRule.values) {
        expect(
          counts[rule],
          greaterThan(0),
          reason: 'Expected $rule on page 2',
        );
      }

      // Line 2 opens with `الٓمٓ` -> 6-count Madd Lazim on لٓ and مٓ.
      expect(tags[2][1], TajweedRule.maddNecessary); // ل
      expect(tags[2][2], TajweedRule.maddNecessary); // ٓ
      expect(tags[2][3], TajweedRule.maddNecessary); // م
      expect(tags[2][4], TajweedRule.maddNecessary); // ٓ
    });

    test('classifies every page 1..604 without throwing', () {
      var totalTagged = 0;
      for (var p = 1; p <= MadinaPageData.totalPages; p++) {
        final page = data.page(p);
        final tags = TajweedClassifier.classifyPage(page);
        expect(tags.length, page.lines.length);
        for (var li = 0; li < page.lines.length; li++) {
          final lineLen = page.lines[li].text.length;
          for (final idx in tags[li].keys) {
            expect(idx, inInclusiveRange(0, lineLen - 1));
            totalTagged++;
          }
        }
      }
      expect(totalTagged, greaterThan(140000));
    });

    test('classifyText handles standalone Uthmani verses', () {
      final result = TajweedClassifier.classifyText(
        'الٓمٓ ۝١ ذَٰلِكَ بِٱلْغَيْبِ',
      );
      expect(result[1], TajweedRule.maddNecessary);
      expect(result.values, contains(TajweedRule.maddNormal));
      expect(result.values, contains(TajweedRule.silent));
    });
  });

  group('TajweedPalette and layout integration', () {
    test('forInk picks light vs dark automatically and supports copyWith', () {
      expect(
        TajweedPalette.forInk(const Color(0xFF1E1914)),
        TajweedPalette.light,
      );
      expect(
        TajweedPalette.forInk(const Color(0xFFECE7DF)),
        TajweedPalette.dark,
      );
      final custom = TajweedPalette.light.copyWith(
        ghunnah: const Color(0xFF112233),
      );
      expect(custom.colorFor(TajweedRule.ghunnah), const Color(0xFF112233));
      expect(custom, isNot(TajweedPalette.light));
    });

    test('per-character Tajweed colours cause zero shaping width drift', () {
      for (final pageNumber in [1, 2, 3, 604]) {
        final page = data.page(pageNumber);
        final plain = KhattLayoutBuilder.build(
          page: page,
          pageWidth: 720,
          inkColor: const Color(0xFF1E1914),
          headerInkColor: const Color(0xFF1E1914),
          shaper: shaper,
          spaceWidth: spaceWidth,
        );
        final colored = KhattLayoutBuilder.build(
          page: page,
          pageWidth: 720,
          inkColor: const Color(0xFF1E1914),
          headerInkColor: const Color(0xFF1E1914),
          shaper: shaper,
          spaceWidth: spaceWidth,
          tajweedPalette: TajweedPalette.light,
        );
        addTearDown(() {
          plain.dispose();
          colored.dispose();
        });

        expect(colored.lines.length, plain.lines.length);
        for (var li = 0; li < plain.lines.length; li++) {
          final pLine = plain.lines[li];
          final cLine = colored.lines[li];
          expect(cLine.runs.length, pLine.runs.length);
          for (var ri = 0; ri < pLine.runs.length; ri++) {
            expect(
              cLine.runs[ri].painter.width,
              closeTo(pLine.runs[ri].painter.width, 0.05),
              reason: 'width drift on page $pageNumber line $li run $ri',
            );
          }
        }
      }
    });

    test('KhattLayoutKey isolates cached plain vs Tajweed layouts', () {
      const kPlain = KhattLayoutKey(
        page: 3,
        width: 400,
        inkColor: 0xFF1E1914,
        headerInkColor: 0xFF1E1914,
      );
      const kLight = KhattLayoutKey(
        page: 3,
        width: 400,
        inkColor: 0xFF1E1914,
        headerInkColor: 0xFF1E1914,
        tajweedPalette: TajweedPalette.light,
      );
      const kDark = KhattLayoutKey(
        page: 3,
        width: 400,
        inkColor: 0xFF1E1914,
        headerInkColor: 0xFF1E1914,
        tajweedPalette: TajweedPalette.dark,
      );
      expect(kPlain, isNot(kLight));
      expect(kLight, isNot(kDark));
      expect(kLight.hashCode, isNot(kPlain.hashCode));
    });

    testWidgets('MushafKhattPage toggles tajweedColors live', (tester) async {
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.rtl,
          child: Center(
            child: MushafKhattPage(
              pageNumber: 2,
              width: 360,
              inkColor: Color(0xFF1E1914),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(MushafKhattPage), findsOneWidget);

      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.rtl,
          child: Center(
            child: MushafKhattPage(
              pageNumber: 2,
              width: 360,
              inkColor: Color(0xFF1E1914),
              tajweedColors: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(MushafKhattPage), findsOneWidget);
    });
  });
}
