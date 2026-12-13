import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The bundled Digital Khatt Madani Mushaf font editions.
///
/// Both are SIL OFL 1.1 calligraphic fonts from Digital Khatt (TarteelAI) and
/// share the exact same pure-Flutter justification engine.
enum MushafScript {
  /// Classic 1405H Madinah print (`oldmadina.otf`): bolder, upright strokes.
  classic1405h(
    id: 'classic_1405h',
    label: 'Classic',
    subtitle: '1405H',
    fontFamily: 'DigitalKhattOldMadina',
    assetPath: 'packages/quran_mushaf/assets/oldmadina.otf',
  ),

  /// Modern 1421H Madinah print (`madina.otf`): lighter, fluid Naskh strokes.
  modern1421h(
    id: 'modern_1421h',
    label: 'Modern',
    subtitle: '1421H',
    fontFamily: 'DigitalKhattMadina',
    assetPath: 'packages/quran_mushaf/assets/madina.otf',
  );

  const MushafScript({
    required this.id,
    required this.label,
    required this.subtitle,
    required this.fontFamily,
    required this.assetPath,
  });

  /// Stable id, safe to persist in settings (`classic_1405h`, `modern_1421h`).
  final String id;

  /// Short human label for a switcher (`Classic`, `Modern`).
  final String label;

  /// The print year a switcher shows under the label (`1405H`, `1421H`).
  final String subtitle;

  /// The `FontLoader` family name the font is registered under.
  final String fontFamily;

  /// The bundled asset that carries the font.
  final String assetPath;

  /// The script whose [id] is [id], or [classic1405h] when nothing matches.
  static MushafScript fromId(String? id) {
    for (final s in values) {
      if (s.id == id) return s;
    }
    return classic1405h;
  }
}

/// Loads Digital Khatt Madina fonts on demand into the Flutter engine's font
/// registry.
///
/// The fonts are bundled as plain assets (`packages/quran_mushaf/assets/
/// oldmadina.otf` and `packages/quran_mushaf/assets/madina.otf`) and are
/// deliberately **not** declared under `fonts:` in `pubspec.yaml`: registering
/// multi-megabyte OpenType fonts at cold start costs launch time even for
/// readers who never open the Quran. Each edition loads lazily on first use and
/// is cached for the session — on every platform, including the web.
class DigitalKhattFontLoader {
  DigitalKhattFontLoader._();

  /// Default font family name (Classic 1405H).
  static const String fontFamily = 'DigitalKhattOldMadina';

  /// Default asset path (Classic 1405H).
  static const String assetPath = 'packages/quran_mushaf/assets/oldmadina.otf';

  static final Map<MushafScript, Future<void>> _loading = {};
  static final Set<MushafScript> _loaded = {};

  /// Whether [script] is registered and safe to lay text out with.
  static bool isLoaded([MushafScript script = MushafScript.classic1405h]) =>
      _loaded.contains(script);

  /// Registers [script] exactly once; every later call reuses the same future.
  static Future<void> ensureLoaded([
    MushafScript script = MushafScript.classic1405h,
  ]) {
    return _loading[script] ??= _load(script).then(
      (_) => _loaded.add(script),
      onError: (Object error, StackTrace stack) {
        _loading.remove(script);
        Error.throwWithStackTrace(error, stack);
      },
    );
  }

  static Future<void> _load(MushafScript script) async {
    final data = await _readAsset(script.assetPath);
    final loader = FontLoader(script.fontFamily)
      ..addFont(Future<ByteData>.value(data));
    await loader.load();
  }

  /// Reads a bundled font asset of this package, accepting either the package
  /// prefixed key (`packages/quran_mushaf/assets/...`) that a host app resolves
  /// or the bare key (`assets/...`) that the package's own `flutter test`
  /// bundle uses.
  static Future<ByteData> _readAsset(String path) async {
    try {
      return await rootBundle.load(path);
    } catch (_) {
      final bare = path.replaceFirst('packages/quran_mushaf/', '');
      if (bare == path) rethrow;
      return rootBundle.load(bare);
    }
  }

  /// Test hook: forget loaded fonts so a suite can exercise a cold start.
  @visibleForTesting
  static void resetForTesting() {
    _loading.clear();
    _loaded.clear();
  }
}
