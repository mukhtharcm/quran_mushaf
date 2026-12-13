/// A 100% offline, pure-Flutter renderer for the 15-line Madani Mushaf, drawn
/// as vector text from the Digital Khatt OpenType fonts.
///
/// Two calligraphic editions ship with the package — Classic 1405H
/// (`oldmadina.otf`) and Modern 1421H (`madina.otf`) — and both are laid out by
/// a pure-Dart port of Digital Khatt's kashida justification engine, so every
/// line lands on the printed page's own column width with no images, no
/// network and no `dart:io`.
///
/// ```dart
/// import 'package:flutter/material.dart';
/// import 'package:quran_mushaf/quran_mushaf.dart';
///
/// final double width = MediaQuery.sizeOf(context).width;
/// MushafKhattPage(
///   pageNumber: 1,
///   width: width,
///   inkColor: const Color(0xFF1E1914),
///   script: MushafScript.classic1405h,
/// );
/// ```
///
/// Every word keeps its own box, so ayah highlights, word highlights and the
/// Mistake Checker's underlines are exact rather than estimated:
///
/// ```dart
/// MushafKhattPage(
///   pageNumber: 3,
///   width: width,
///   inkColor: const Color(0xFF1E1914),
///   ayahHighlights: const [
///     KhattAyahHighlight(page: 3, surah: 2, ayah: 9, color: Colors.blue),
///   ],
///   wordHighlights: const [
///     KhattWordHighlight(
///       page: 3,
///       surah: 2,
///       ayah: 14,
///       word: 3,
///       color: Colors.red,
///       underline: true,
///     ),
///   ],
///   onLongPressAyah: (surah, ayah, details) => debugPrint('$surah:$ayah'),
/// );
/// ```
///
/// For the pure-Dart justification engine on its own, import
/// `package:quran_mushaf/justify.dart`.
library;

export 'src/flutter_shaper.dart'
    show FlutterTextPainterShaper, buildJustifiedTextSpan;
export 'src/font_loader.dart' show DigitalKhattFontLoader, MushafScript;
export 'src/justify/hb_shaper.dart'
    show HbFeature, HbGlyph, HbShaper, OutlineCommand;
export 'src/khatt_layout.dart';
export 'src/khatt_metrics.dart';
export 'src/madina_page_data.dart';
export 'src/mushaf_khatt_page.dart';
export 'src/tajweed.dart';
