import 'package:flutter_test/flutter_test.dart';
import 'package:mushaf_khatt/mushaf_khatt.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MadinaPageData data;

  setUpAll(() async {
    data = await MadinaPageData.instance();
  });

  test('loads all 604 pages, 114 surahs, and 6236 ayahs cleanly', () {
    final surahs = <int>{};
    final ayahs = <(int, int)>{};

    for (var p = 1; p <= MadinaPageData.totalPages; p++) {
      final page = data.page(p);
      expect(page.number, p);
      expect(page.lines, isNotEmpty, reason: 'page $p has no lines');

      for (final line in page.lines) {
        for (final word in line.words) {
          surahs.add(word.surah);
          ayahs.add((word.surah, word.ayah));
          expect(word.word, greaterThan(0));
        }
      }
    }

    expect(surahs.length, 114);
    expect(ayahs.length, 6236);
  });

  test('spot-checks Al-Fatihah, Al-Baqarah, At-Tawbah, Al-Ikhlas, An-Nas', () {
    // Al-Fatihah (1:1..1:7) on Page 1
    final p1 = data.page(1);
    expect(p1.isOpeningPage, isTrue);
    expect(p1.wordsFor(1, 1).length, 4);
    expect(p1.wordsFor(1, 7), isNotEmpty);

    // Al-Baqarah (2:1..2:5) on Page 2
    final p2 = data.page(2);
    expect(p2.isOpeningPage, isTrue);
    expect(p2.wordsFor(2, 1).length, 1);
    expect(p2.wordsFor(2, 5), isNotEmpty);

    // At-Tawbah (9:1) on Page 187 — no standalone Basmala
    final p187 = data.page(187);
    expect(p187.wordsFor(9, 1), isNotEmpty);
    expect(
      p187.lines.where((l) => l.kind == MadinaLineKind.basmala),
      isEmpty,
    );

    // Al-Ikhlas (112), Al-Falaq (113), An-Nas (114) on Page 604
    final p604 = data.page(604);
    expect(p604.wordsFor(112, 1), isNotEmpty);
    expect(p604.wordsFor(112, 4), isNotEmpty);
    expect(p604.wordsFor(113, 1), isNotEmpty);
    expect(p604.wordsFor(114, 6), isNotEmpty);
  });
}
