import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_mushaf/quran_mushaf.dart';

/// Where the reviewer can find the rendered pages (git-ignored).
const String qaDirectory = 'test/.rendered';

const double _pageWidth = 720;
const Color _ink = Color(0xFF1E1914);
const Color _paper = Color(0xFFFAF6EE);
const Color _accent = Color(0xFF8A642E);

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

  KhattPageLayout layoutFor(
    int pageNumber, {
    double width = _pageWidth,
    Color ink = _ink,
  }) {
    return KhattLayoutBuilder.build(
      page: data.page(pageNumber),
      pageWidth: width,
      inkColor: ink,
      headerInkColor: ink,
      shaper: shaper,
      spaceWidth: spaceWidth,
    );
  }

  group('layout and hit testing', () {
    test('a 15-line page has one layout per line and covers the page', () {
      final layout = layoutFor(3);
      addTearDown(layout.dispose);

      expect(layout.lines.length, 15);
      expect(layout.size.width, _pageWidth);
      expect(
        layout.size.height,
        closeTo(MushafKhattPage.heightFor(_pageWidth, 3), 0.001),
      );

      for (final line in layout.lines) {
        expect(line.width, greaterThan(0));
        expect(line.band.left, greaterThanOrEqualTo(0));
        expect(
          line.band.right,
          lessThanOrEqualTo(_pageWidth + 0.001),
        );
        for (final run in line.runs) {
          expect(run.rect.width, greaterThan(0));
          expect(run.rect.left, greaterThanOrEqualTo(0));
          expect(run.rect.right, lessThanOrEqualTo(_pageWidth + 0.001));
        }
      }
    });

    test('every ayah word gets a box on its own line', () {
      final layout = layoutFor(3);
      addTearDown(layout.dispose);

      // Page 3 carries Al-Baqarah 6..16.
      for (var ayah = 6; ayah <= 16; ayah++) {
        final words = data.page(3).wordsFor(2, ayah);
        expect(words, isNotEmpty, reason: '2:$ayah has no words');

        for (final word in words) {
          final rect = layout.rectForWord(2, ayah, word.word);
          expect(rect, isNotNull, reason: 'no box for 2:$ayah#${word.word}');
          expect(rect!.width, greaterThan(0.5));
          expect(rect.height, greaterThan(0.5));
        }

        // Words read right to left: word 1 is the right-most on its line.
        final first = layout.rectForWord(2, ayah, 1);
        final last = layout.rectForWord(2, ayah, words.length);
        if (first != null &&
            last != null &&
            first.center.dy == last.center.dy) {
          expect(first.left, greaterThan(last.left));
        }
      }
    });

    test('long-press resolves the exact ayah and word under the point', () {
      final layout = layoutFor(3);
      addTearDown(layout.dispose);

      for (final ayah in [6, 7, 9, 12, 16]) {
        final words = data.page(3).wordsFor(2, ayah);
        for (final word in [words.first, words.last]) {
          final rect = layout.rectForWord(2, ayah, word.word)!;
          final hit = layout.hitTest(rect.center);
          expect(hit, isNotNull);
          expect(hit!.surah, 2);
          expect(hit.ayah, ayah);
          expect(hit.word, word.word);
        }
      }
    });

    test('a point anywhere on the page resolves to a real ayah or null', () {
      final layout = layoutFor(3);
      addTearDown(layout.dispose);

      for (final point in [
        Offset.zero,
        Offset(_pageWidth / 2, layout.size.height / 2),
        Offset(_pageWidth - 1, layout.size.height - 1),
      ]) {
        final hit = layout.hitTest(point);
        if (hit != null) {
          expect(hit.surah, inInclusiveRange(1, 114));
          expect(hit.ayah, greaterThan(0));
          expect(hit.word, greaterThan(0));
        }
      }
    });

    test('a page that does not carry an ayah has no band for it', () {
      final layout = layoutFor(3);
      addTearDown(layout.dispose);

      expect(layout.bandsForAyah(2, 6), isNotEmpty);
      // Ayah 2:17 lives on page 4.
      expect(layout.bandsForAyah(2, 17), isEmpty);
      expect(layout.rectForWord(2, 17, 1), isNull);
    });

    test('opening pages render eight lines centred in a full page', () {
      final layout = layoutFor(1);
      addTearDown(layout.dispose);

      expect(layout.lines.length, 8);
      expect(layout.size.height, closeTo(layoutFor(3).size.height, 0.001));

      final blockTop = layout.lines.first.band.top;
      final blockBottom = layout.lines.last.band.bottom;
      final topSpace = blockTop;
      final bottomSpace = layout.size.height - blockBottom;
      expect((topSpace - bottomSpace).abs(), lessThan(layout.slotHeight));

      // Centred Arabic lines must still place words right-to-left:
      // in 1:1 ("بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ"), word 1 is to the right of word 4.
      final firstWord = layout.rectForWord(1, 1, 1)!;
      final lastWord = layout.rectForWord(1, 1, 4)!;
      expect(firstWord.left, greaterThan(lastWord.left));
    });

    test('a wider page scales the text up, never wrapping a line', () {
      final narrow = layoutFor(3, width: 360);
      final wide = layoutFor(3, width: 720);
      addTearDown(narrow.dispose);
      addTearDown(wide.dispose);

      expect(wide.fontSize, greaterThan(narrow.fontSize));
      for (final line in narrow.lines) {
        for (final run in line.runs) {
          expect(run.rect.width, greaterThan(0));
          expect(run.rect.right, lessThanOrEqualTo(narrow.lineWidth + 40));
        }
        expect(line.width, lessThanOrEqualTo(narrow.lineWidth + 0.5));
      }
    });
    test('every one of the 114 surah headers stays inside its cartouche box',
        () {
      var checked = 0;
      for (var p = 1; p <= MadinaPageData.totalPages; p++) {
        final page = data.page(p);
        if (!page.lines.any((l) => l.kind == MadinaLineKind.surahHeader)) {
          continue;
        }
        final layout = layoutFor(p, width: 390);
        for (final line in layout.lines) {
          if (!line.isHeader) continue;
          checked++;
          final run = line.runs.single;
          // Must stay well inside the inner space between the end-cap medallions.
          expect(
            run.rect.width,
            lessThanOrEqualTo(layout.lineWidth * 0.72 + 0.5),
            reason: 'page $p header too wide: ${line.line.text}',
          );
          expect(
            run.rect.top,
            greaterThanOrEqualTo(line.band.top - 1.0),
            reason: 'page $p header clips top: ${line.line.text}',
          );
          expect(
            run.rect.bottom,
            lessThanOrEqualTo(line.band.bottom + 1.0),
            reason: 'page $p header clips bottom: ${line.line.text}',
          );
        }
        layout.dispose();
      }
      expect(checked, 114);
    });

    test('all 15 Sajdah verses get an overline on the exact sajdah phrase', () {
      var matchedSajdahs = 0;
      for (var p = 1; p <= MadinaPageData.totalPages; p++) {
        final page = data.page(p);
        // Only build pages that carry a Sajdah mark or immediately precede one.
        final hasSajdah = page.lines.any((l) => l.text.contains('\u06E9'));
        if (!hasSajdah) continue;
        final layout = layoutFor(p, width: 390);
        for (final line in layout.lines) {
          if (line.sajdahRect != null) matchedSajdahs++;
        }
        layout.dispose();
      }
      expect(matchedSajdahs, 15);
    });

    test('both Classic 1405H and Modern 1421H scripts load cleanly', () async {
      await DigitalKhattFontLoader.ensureLoaded(MushafScript.classic1405h);
      await DigitalKhattFontLoader.ensureLoaded(MushafScript.modern1421h);
      expect(
          DigitalKhattFontLoader.isLoaded(MushafScript.classic1405h), isTrue);
      expect(DigitalKhattFontLoader.isLoaded(MushafScript.modern1421h), isTrue);
    });
  });

  group('rendered pages', () {
    Future<void> writePng(ui.Image image, String name) async {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final directory = Directory(qaDirectory);
      if (!directory.existsSync()) {
        directory.createSync(recursive: true);
      }
      File('$qaDirectory/$name').writeAsBytesSync(bytes!.buffer.asUint8List());
    }

    Future<void> renderToPng(
      KhattPageLayout layout,
      String name, {
      Color paper = _paper,
      Color ink = _ink,
      List<KhattAyahHighlight> ayahHighlights = const [],
      List<KhattAyahHighlight> outlinedAyahHighlights = const [],
      List<KhattWordHighlight> wordHighlights = const [],
    }) async {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawRect(Offset.zero & layout.size, Paint()..color = paper);

      KhattPagePainter(
        layout: layout,
        inkColor: ink,
        paperColor: null,
        accentColor: _accent,
        ayahHighlights: ayahHighlights,
        outlinedAyahHighlights: outlinedAyahHighlights,
        wordHighlights: wordHighlights,
        showFrame: true,
      ).paint(canvas, layout.size);

      final picture = recorder.endRecording();
      final image = await picture.toImage(
        layout.size.width.toInt(),
        layout.size.height.toInt(),
      );
      picture.dispose();
      await writePng(image, name);
      image.dispose();
    }

    testWidgets('page 1 — Al-Fatihah, the opening leaf', (tester) async {
      await tester.runAsync(() async {
        final layout = layoutFor(1);
        await renderToPng(layout, 'page_001.png');
        layout.dispose();
      });
    });

    testWidgets('page 2 — Al-Baqarah 1-5 and the Basmala', (tester) async {
      await tester.runAsync(() async {
        final layout = layoutFor(2);
        await renderToPng(layout, 'page_002.png');
        layout.dispose();
      });
    });

    testWidgets('page 3 — plain page', (tester) async {
      await tester.runAsync(() async {
        final layout = layoutFor(3);
        await renderToPng(layout, 'page_003.png');
        layout.dispose();
      });
    });

    testWidgets('page 3 — ayah, word and mistake highlights', (tester) async {
      await tester.runAsync(() async {
        final layout = layoutFor(3);
        await renderToPng(
          layout,
          'page_003_highlights.png',
          ayahHighlights: const [
            KhattAyahHighlight(
              page: 3,
              surah: 2,
              ayah: 9,
              color: Color(0xFF1565C0),
            ),
          ],
          outlinedAyahHighlights: const [
            KhattAyahHighlight(
              page: 3,
              surah: 2,
              ayah: 11,
              color: Color(0xFF8A642E),
              outlined: true,
            ),
          ],
          wordHighlights: const [
            KhattWordHighlight(
              page: 3,
              surah: 2,
              ayah: 12,
              word: 2,
              color: Color(0xFF1565C0),
            ),
            KhattWordHighlight(
              page: 3,
              surah: 2,
              ayah: 13,
              word: 1,
              color: Color(0xFF1565C0),
              outlined: true,
            ),
            KhattWordHighlight(
              page: 3,
              surah: 2,
              ayah: 14,
              word: 3,
              color: Color(0xFFC62828),
              underline: true,
            ),
          ],
        );
        layout.dispose();
      });
    });

    testWidgets('page 603 — three surah headers on one page', (tester) async {
      await tester.runAsync(() async {
        final layout = layoutFor(603);
        await renderToPng(layout, 'page_603.png');
        layout.dispose();
      });
    });

    testWidgets('page 604 — three surah headers on one page', (tester) async {
      await tester.runAsync(() async {
        final layout = layoutFor(604);
        await renderToPng(layout, 'page_604.png');
        layout.dispose();
      });
    });

    testWidgets('page 341 — longest surah header (Al-Muminun)', (tester) async {
      await tester.runAsync(() async {
        final layout = layoutFor(341);
        await renderToPng(layout, 'page_341.png');
        layout.dispose();
      });
    });

    testWidgets('page 3 — dark reader theme', (tester) async {
      await tester.runAsync(() async {
        final layout = layoutFor(3, ink: const Color(0xFFECE3D5));
        await renderToPng(
          layout,
          'page_003_dark.png',
          paper: const Color(0xFF151310),
          ink: const Color(0xFFECE3D5),
          wordHighlights: const [
            KhattWordHighlight(
              page: 3,
              surah: 2,
              ayah: 14,
              word: 3,
              color: Color(0xFFE57373),
              underline: true,
            ),
          ],
        );

        // Verify Classic 1405H (oldmadina.otf COLR rosette) paints ayah digits
        // in dark ink on dark themes so they stay visible on the white disc.
        var rosetteCount = 0;
        for (final line in layout.lines) {
          for (final run in line.runs) {
            final text = line.line.text.substring(run.start, run.end);
            if (!text.contains('\u06DD')) continue;
            rosetteCount++;
            final span = run.painter.text! as TextSpan;
            expect(
              span.style!.color!.computeLuminance(),
              lessThan(0.2),
              reason: 'dark-mode Classic 1405H rosette digits must be dark ink',
            );
          }
        }
        expect(rosetteCount, greaterThan(0));
        layout.dispose();

        // Modern 1421H (madina.otf) is monochrome (no COLR white disc), so its
        // rosette tokens must keep the bright inkColor on dark themes.
        await DigitalKhattFontLoader.ensureLoaded(MushafScript.modern1421h);
        final modernShaper = FlutterTextPainterShaper(
          fontFamily: MushafScript.modern1421h.fontFamily,
        );
        final modernLayout = KhattLayoutBuilder.build(
          page: data.page(3),
          pageWidth: _pageWidth,
          inkColor: const Color(0xFFECE3D5),
          headerInkColor: const Color(0xFFECE3D5),
          shaper: modernShaper,
          spaceWidth: modernShaper.measure(' ', const []).toDouble(),
          fontFamily: MushafScript.modern1421h.fontFamily,
        );
        for (final line in modernLayout.lines) {
          for (final run in line.runs) {
            final text = line.line.text.substring(run.start, run.end);
            if (!text.contains('\u06DD')) continue;
            final span = run.painter.text! as TextSpan;
            expect(span.style!.color, const Color(0xFFECE3D5));
          }
        }
        modernLayout.dispose();
      });
    });
  });

  group('widget', () {
    testWidgets('renders a page and reports the ayah under a long press',
        (tester) async {
      const width = 360.0;
      // Warm the cache so the page resolves on the first frame.
      final warm = layoutFor(3, width: width);
      final target = warm.rectForWord(2, 9, 2)!;
      final size = warm.size;

      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final controller = MushafKhattPageController();
      int? hitSurah;
      int? hitAyah;

      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: MushafKhattPage(
            pageNumber: 3,
            width: width,
            inkColor: _ink,
            controller: controller,
            onLongPressAyah: (surah, ayah, _) {
              hitSurah = surah;
              hitAyah = ayah;
            },
          ),
        ),
      );

      await tester.pump();
      await tester.pump();

      expect(controller.layout, isNotNull);
      expect(controller.boundsForAyah(2, 9), isNotNull);

      final gesture = await tester.startGesture(target.center);
      await tester.pump(const Duration(milliseconds: 700));
      await gesture.up();
      await tester.pump();

      expect(hitSurah, 2);
      expect(hitAyah, 9);

      warm.dispose();
    });
  });
}
