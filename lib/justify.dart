/// The pure-Dart kashida justification engine behind [MushafKhattPage].
///
/// A line-for-line Dart port of DigitalKhatt's `just.service.ts`
/// (`qurantext.service.ts` for the geometry), MIT licensed, with no Flutter
/// dependency at all except for the shaper you supply: [HbShaper] is the only
/// platform seam, and `FlutterTextPainterShaper` in
/// `package:quran_mushaf/quran_mushaf.dart` implements it on top of Flutter's
/// own text stack.
///
/// Import this library only if you want to justify Arabic text yourself, for
/// example to reuse the same engine for a different Mushaf layout or for
/// on-screen proofing tools:
///
/// ```dart
/// import 'package:quran_mushaf/justify.dart';
/// import 'package:quran_mushaf/quran_mushaf.dart'; // FlutterTextPainterShaper
///
/// final shaper = FlutterTextPainterShaper();
/// final info = analyzeLineForJust(line);
/// final result = justifyLine(info, shaper, ratio, spaceWidth);
/// ```
library;

export 'src/justify/engine.dart' show justifyLine;
export 'src/justify/hb_shaper.dart';
export 'src/justify/line_analyzer.dart' show analyzeLineForJust;
export 'src/justify/types.dart';
