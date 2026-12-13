// A minimal, complete Mushaf reader built with `quran_mushaf`.
//
// It shows everything the package is for, with no other dependency:
//   * a 604-page, right-to-left `PageView.builder` (swipe left to read on),
//   * Classic 1405H / Modern 1421H script switching,
//   * Light / Sepia / Dark reader themes,
//   * a page jumper, an example ayah highlight and an example word highlight,
//   * a long-press that reports the exact `surah:ayah#word` under the finger.
//
// `package:flutter/material.dart` is deprecated from Flutter 3.50 in favour of
// the separate `material_ui` package. This example deliberately stays on the
// SDK's bundled Material so it builds on every Flutter 3.x.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:quran_mushaf/quran_mushaf.dart';

void main() => runApp(const MushafReaderApp());

/// The three reader themes the example ships with.
enum ReaderTheme {
  /// Warm white paper, near-black ink.
  light(
    label: 'Light',
    paper: Color(0xFFFAF6EE),
    ink: Color(0xFF1E1914),
    accent: Color(0xFF8A642E),
    canvas: Color(0xFFEDE7DB),
  ),

  /// Aged sepia paper.
  sepia(
    label: 'Sepia',
    paper: Color(0xFFF3E4C4),
    ink: Color(0xFF3B2A12),
    accent: Color(0xFF8B5E2A),
    canvas: Color(0xFFE3D2AE),
  ),

  /// Night reading: warm light ink on a near-black page.
  dark(
    label: 'Dark',
    paper: Color(0xFF151310),
    ink: Color(0xFFECE3D5),
    accent: Color(0xFFC9A768),
    canvas: Color(0xFF090807),
  );

  const ReaderTheme({
    required this.label,
    required this.paper,
    required this.ink,
    required this.accent,
    required this.canvas,
  });

  /// Short name for the theme chips.
  final String label;

  /// The page colour.
  final Color paper;

  /// The calligraphy colour.
  final Color ink;

  /// Frame, banner and ornament colour.
  final Color accent;

  /// The colour behind the page.
  final Color canvas;
}

/// The example app.
class MushafReaderApp extends StatefulWidget {
  /// Creates the example app.
  const MushafReaderApp({super.key});

  @override
  State<MushafReaderApp> createState() => _MushafReaderAppState();
}

class _MushafReaderAppState extends State<MushafReaderApp> {
  final PageController _controller = PageController();

  MushafScript _script = MushafScript.classic1405h;
  ReaderTheme _theme = ReaderTheme.light;
  bool _tajweed = false;
  int _page = 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goTo(int page) {
    setState(() => _page = page);
    _controller.jumpToPage(page - 1);
  }

  @override
  Widget build(BuildContext context) {
    final theme = _theme;

    return MaterialApp(
      title: 'Quran Mushaf',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: theme.accent),
        scaffoldBackgroundColor: theme.canvas,
      ),
      home: Scaffold(
        backgroundColor: theme.canvas,
        body: SafeArea(
          child: Column(
            children: [
              _Toolbar(
                script: _script,
                theme: theme,
                tajweed: _tajweed,
                onScript: (script) => setState(() => _script = script),
                onTheme: (nextTheme) => setState(() => _theme = nextTheme),
                onToggleTajweed: () => setState(() => _tajweed = !_tajweed),
              ),
              Expanded(
                child: Directionality(
                  // A Mushaf reads right to left: page 1 is on the right and
                  // swiping left turns to the next page.
                  textDirection: TextDirection.rtl,
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: MadinaPageData.totalPages,
                    onPageChanged: (index) => setState(() => _page = index + 1),
                    itemBuilder: (context, index) => _PageView(
                      pageNumber: index + 1,
                      script: _script,
                      theme: theme,
                      tajweed: _tajweed,
                    ),
                  ),
                ),
              ),
              _Footer(page: _page, onJump: _goTo, theme: theme),
            ],
          ),
        ),
      ),
    );
  }
}

/// One page, fitted to the space it is given.
class _PageView extends StatelessWidget {
  const _PageView({
    required this.pageNumber,
    required this.script,
    required this.theme,
    required this.tajweed,
  });

  final int pageNumber;
  final MushafScript script;
  final ReaderTheme theme;
  final bool tajweed;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // A Mushaf page has a fixed shape: fit it to whichever side runs out
        // first, then centre it.
        final aspect = KhattPageMetrics.pageAspectRatio;
        final width = constraints.maxWidth < constraints.maxHeight * aspect
            ? constraints.maxWidth
            : constraints.maxHeight * aspect;

        return Center(
          child: RepaintBoundary(
            child: MushafKhattPage(
              pageNumber: pageNumber,
              width: width,
              script: script,
              tajweedColors: tajweed,
              inkColor: theme.ink,
              paperColor: theme.paper,
              accentColor: theme.accent,
              // An example ayah band (Al-Baqarah 2:9) and an outlined one
              // (2:11), plus a word mark (2:14, word 3). They only ever show on
              // the page they belong to.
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
                  ayah: 14,
                  word: 3,
                  color: Color(0xFFC62828),
                  underline: true,
                ),
              ],
              onLongPressAyah: (surah, ayah, details) {
                final hit = details.localPosition;
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(
                      duration: const Duration(seconds: 2),
                      content: Text(
                        'Page $pageNumber · long press → $surah:$ayah '
                        'at ${hit.dx.toStringAsFixed(0)},'
                        '${hit.dy.toStringAsFixed(0)}',
                      ),
                    ),
                  );
              },
              placeholder: Center(
                child: SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: theme.accent,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Script and theme switchers.
class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.script,
    required this.theme,
    required this.tajweed,
    required this.onScript,
    required this.onTheme,
    required this.onToggleTajweed,
  });

  final MushafScript script;
  final ReaderTheme theme;
  final bool tajweed;
  final ValueChanged<MushafScript> onScript;
  final ValueChanged<ReaderTheme> onTheme;
  final VoidCallback onToggleTajweed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 2),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final value in MushafScript.values)
            _Chip(
              label: '${value.label} ${value.subtitle}',
              selected: value == script,
              theme: theme,
              onTap: () => onScript(value),
            ),
          const SizedBox(width: 6),
          for (final value in ReaderTheme.values)
            _Chip(
              label: value.label,
              selected: value == theme,
              theme: theme,
              onTap: () => onTheme(value),
            ),
          const SizedBox(width: 6),
          _Chip(
            label: 'Tajweed',
            selected: tajweed,
            theme: theme,
            onTap: onToggleTajweed,
          ),
        ],
      ),
    );
  }
}

/// Page jumper and page counter.
class _Footer extends StatelessWidget {
  const _Footer({
    required this.page,
    required this.onJump,
    required this.theme,
  });

  final int page;
  final ValueChanged<int> onJump;
  final ReaderTheme theme;

  static const List<int> _jumps = [1, 2, 3, 187, 293, 341, 604];

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              for (final target in _jumps)
                _Chip(
                  label: 'p$target',
                  selected: target == page,
                  theme: theme,
                  onTap: () => onJump(target),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: Text(
            'Page $page of ${MadinaPageData.totalPages}',
            style: TextStyle(
              fontSize: 12,
              letterSpacing: 0.4,
              color: theme.ink.withValues(alpha: 0.55),
            ),
          ),
        ),
      ],
    );
  }
}

/// A small selectable pill.
class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.theme,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final ReaderTheme theme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? theme.accent.withValues(alpha: 0.16)
              : theme.ink.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? theme.accent.withValues(alpha: 0.6)
                : theme.ink.withValues(alpha: 0.12),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected ? theme.accent : theme.ink.withValues(alpha: 0.75),
          ),
        ),
      ),
    );
  }
}
