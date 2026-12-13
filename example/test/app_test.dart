// See the note in `lib/main.dart`: the example stays on the SDK's bundled
// Material, which Flutter 3.50 deprecates in favour of `material_ui`.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mushaf/quran_mushaf.dart';
import 'package:quran_mushaf_example/main.dart';

/// Verifies the package from the outside: `example/` is an ordinary host app, so
/// this suite proves the fonts and the page data resolve from a *dependency*
/// (`packages/quran_mushaf/assets/...`), not only from the package's own tests.
///
/// The assets are loaded in `setUpAll` on purpose: `rootBundle` needs the test
/// binding's own event loop, so it cannot be awaited inside `tester.runAsync`.
void main() {
  setUpAll(() async {
    await DigitalKhattFontLoader.ensureLoaded(MushafScript.classic1405h);
    await DigitalKhattFontLoader.ensureLoaded(MushafScript.modern1421h);
    await MadinaPageData.instance();
  });

  testWidgets('the example renders a full Mushaf page', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const MushafReaderApp());
    await tester.pump();

    // The chrome is there before any page is laid out.
    expect(find.text('Page 1 of 604'), findsOneWidget);
    expect(find.text('Classic 1405H'), findsOneWidget);
    expect(find.text('Modern 1421H'), findsOneWidget);

    final layout = _paintedLayout(tester);
    expect(layout.pageNumber, 1);
    expect(layout.lines.length, 8);
    expect(layout.bandsForAyah(1, 1), isNotEmpty);
    expect(layout.rectForWord(1, 1, 1), isNotNull);
  });

  testWidgets('the example switches script, theme and page', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const MushafReaderApp());
    await tester.pump();

    // Modern 1421H lays out the same page in the other calligraphic edition.
    await tester.tap(find.text('Modern 1421H'));
    await tester.pump();
    await tester.pump();
    expect(_paintedLayout(tester).pageNumber, 1);

    // Sepia, then dark: the painter's ink flips to a light colour.
    await tester.tap(find.text('Sepia'));
    await tester.pump();
    await tester.pump();
    expect(_paintedPainter(tester).inkColor, ReaderTheme.sepia.ink);

    await tester.tap(find.text('Dark'));
    await tester.pump();
    await tester.pump();
    expect(_paintedPainter(tester).inkColor, ReaderTheme.dark.ink);
    expect(
        _paintedPainter(tester).inkColor.computeLuminance(), greaterThan(0.5));

    // Toggle Color-Coded Tajweed on.
    await tester.tap(find.text('Tajweed'));
    await tester.pump();
    await tester.pump();
    expect(_paintedLayout(tester).pageNumber, 1);

    // Jump straight to the last page.
    await tester.ensureVisible(find.text('p604'));
    await tester.pump();
    await tester.tap(find.text('p604'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Page 604 of 604'), findsOneWidget);

    final layout = _paintedLayout(tester);
    expect(layout.pageNumber, 604);
    expect(layout.lines.length, 15);
    expect(layout.lines.where((line) => line.isHeader).length, 3);
  });

  testWidgets('a long press reports the ayah under the finger', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const MushafReaderApp());
    await tester.pump();

    final layout = _paintedLayout(tester);
    final target = layout.rectForWord(1, 4, 1)!;
    final origin = tester.getTopLeft(find.byType(MushafKhattPage).first);

    final gesture = await tester.startGesture(origin + target.center);
    await tester.pump(const Duration(milliseconds: 700));
    await gesture.up();
    await tester.pump();

    expect(find.textContaining('long press → 1:4'), findsOneWidget);
  });
}

KhattPagePainter _paintedPainter(WidgetTester tester) {
  final paint = tester
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .firstWhere((paint) => paint.painter is KhattPagePainter);
  return paint.painter! as KhattPagePainter;
}

KhattPageLayout _paintedLayout(WidgetTester tester) =>
    _paintedPainter(tester).layout;
