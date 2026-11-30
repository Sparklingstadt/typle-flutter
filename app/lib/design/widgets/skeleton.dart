import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../typle_colors.dart';

/// 読み込み中の画面の形（Swift 版の `LoadingPage`、typle-r の `*Loading.tsx`）。
enum SkeletonKind {
  practice,
  home,
  editor,
  generic;

  /// 開こうとしている道筋に合う形。
  static SkeletonKind forPath(String path) {
    if (path == '/practice') {
      return practice;
    }
    if (path == '/home' || path == '/welcome') {
      return home;
    }
    if (path == '/create' ||
        path == '/packs/create' ||
        path.startsWith('/packs/edit/') ||
        path.startsWith('/edit/list/')) {
      return editor;
    }
    return generic;
  }
}

/// 灰色の四角（`animate-pulse rounded-md bg-muted`）。[width] が null なら行いっぱい、
/// [fraction] は行の幅の割合（`w-1/3` など）。
class SkeletonBlock extends StatelessWidget {
  const SkeletonBlock({
    super.key,
    required this.height,
    this.width,
    this.fraction,
    this.radius = TypleRadius.md,
  });

  final double height;
  final double? width;
  final double? fraction;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final box = DecoratedBox(
      decoration: BoxDecoration(
        color: TypleColors.of(context).muted,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: SizedBox(height: height, width: width),
    );
    if (fraction != null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(widthFactor: fraction, child: box),
      );
    }
    if (width != null) {
      // 狭い幅では置ける幅に縮める（Swift 版の frame が maxWidth で止まるのと同じ）。
      return LayoutBuilder(
        builder: (context, constraints) => Align(
          alignment: Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: constraints.maxWidth),
            child: box,
          ),
        ),
      );
    }
    return box;
  }
}

/// 中身を 2 秒で 1 → 0.5 → 1 と脈動させる（Tailwind の `animate-pulse`）。視差効果を減らす設定では止める。
/// 読み上げは「読み込み中」を 1 回だけ（`role=status` と sr-only の `common.loading`）。
class SkeletonPage extends StatefulWidget {
  const SkeletonPage({super.key, required this.child});

  final Widget child;

  @override
  State<SkeletonPage> createState() => _SkeletonPageState();
}

class _SkeletonPageState extends State<SkeletonPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  );
  late final Animation<double> _opacity = Tween(
    begin: 1.0,
    end: 0.5,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context);
    if (still) {
      _controller.stop();
      _controller.value = 0;
      _started = false;
    } else if (!_started) {
      _started = true;
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      liveRegion: true,
      label: AppLocalizations.of(context).commonLoading,
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _opacity,
          builder: (context, child) => Opacity(
            key: const Key('skeleton-pulse'),
            opacity: _opacity.value,
            child: child,
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

/// 保存データを読んでいるあいだの画面。開く画面の形に合わせる。
class LoadingPage extends StatelessWidget {
  const LoadingPage({super.key, required this.kind});

  final SkeletonKind kind;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: TypleColors.of(context).page,
      child: SkeletonPage(
        child: switch (kind) {
          SkeletonKind.practice => const _PracticeLoading(),
          SkeletonKind.home => const _DashboardLoading(),
          SkeletonKind.editor => const _EditorLoading(),
          SkeletonKind.generic => const _ListLoading(),
        },
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.padding, required this.child, this.radius});

  final EdgeInsets padding;
  final Widget child;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(radius ?? TypleRadius.xl),
        border: Border.all(color: c.border),
      ),
      child: child,
    );
  }
}

Widget _stack(List<Widget> children, {double gap = 0}) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  mainAxisSize: MainAxisSize.min,
  children: [
    for (var i = 0; i < children.length; i++) ...[
      if (i > 0) SizedBox(height: gap),
      children[i],
    ],
  ],
);

/// typle-r の `PracticeLoading.tsx`：練習のカードと単語のカード。広い幅ではリストの列も。
class _PracticeLoading extends StatelessWidget {
  const _PracticeLoading();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        final main = _stack(gap: 24, [
          _Card(
            padding: EdgeInsets.all(wide ? 32 : 20),
            child: _stack(gap: 24, [
              const Row(
                children: [
                  Expanded(child: SkeletonBlock(height: 28, fraction: 1 / 3)),
                  SizedBox(width: 12),
                  SkeletonBlock(height: 36, width: 112),
                ],
              ),
              const SkeletonBlock(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: _stack(gap: 12, const [
                  Center(child: SkeletonBlock(height: 40, width: 320)),
                  Center(child: SkeletonBlock(height: 20, width: 160)),
                ]),
              ),
              const SkeletonBlock(height: 48),
            ]),
          ),
          _Card(
            padding: const EdgeInsets.all(20),
            child: _stack(gap: 12, [
              const SkeletonBlock(height: 20, width: 128),
              for (var i = 0; i < 3; i++) const SkeletonBlock(height: 36),
            ]),
          ),
        ]);
        return SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(
            horizontal: wide ? 48 : 20,
            vertical: 32,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1280),
              child: Row(
                key: const Key('skeleton-practice'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: main),
                  if (wide) ...[
                    const SizedBox(width: 24),
                    SizedBox(
                      key: const Key('skeleton-practice-aside'),
                      width: 320,
                      child: _Card(
                        padding: const EdgeInsets.all(12),
                        child: _stack(gap: 16, [
                          const SkeletonBlock(height: 36),
                          for (var i = 0; i < 5; i++)
                            _stack(gap: 6, const [
                              SkeletonBlock(height: 16, fraction: 3 / 4),
                              SkeletonBlock(height: 14, fraction: 1 / 2),
                            ]),
                        ]),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// typle-r の `DashboardLoading.tsx`：見出しとボタン、続きのカード、週のタイル、推移。
class _DashboardLoading extends StatelessWidget {
  const _DashboardLoading();

  Widget _section(Widget body) => _stack(gap: 12, [
    const SkeletonBlock(height: 24, width: 160),
    const SkeletonBlock(height: 16, width: 256),
    body,
  ]);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 700;
        final gutter = narrow ? 20.0 : 64.0;
        return SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: gutter, vertical: 56),
          child: Column(
            key: const Key('skeleton-home'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: _stack(gap: 8, const [
                      SkeletonBlock(height: 32, width: 224),
                      SkeletonBlock(height: 16, width: 288),
                    ]),
                  ),
                  if (!narrow) ...const [
                    SkeletonBlock(height: 40, width: 128),
                    SizedBox(width: 8),
                    SkeletonBlock(height: 40, width: 160),
                  ],
                ],
              ),
              const SizedBox(height: 44),
              const SkeletonBlock(height: 112, radius: TypleRadius.xl),
              const SizedBox(height: 44),
              _section(
                Row(
                  children: [
                    for (var i = 0; i < 4; i++) ...[
                      if (i > 0) const SizedBox(width: 12),
                      const Expanded(
                        child: SkeletonBlock(
                          key: Key('skeleton-tile'),
                          height: 96,
                          radius: TypleRadius.xl,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 44),
              _section(
                Row(
                  children: [
                    for (var i = 0; i < 2; i++) ...[
                      if (i > 0) const SizedBox(width: 16),
                      const Expanded(
                        child: SkeletonBlock(
                          height: 160,
                          radius: TypleRadius.xl,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// ページの幅（`max-w-3xl` ほど）と余白。
Widget _pageColumn(Key key, List<Widget> children) => SingleChildScrollView(
  physics: const NeverScrollableScrollPhysics(),
  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
  child: Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 800),
      child: Column(
        key: key,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  ),
);

/// typle-r の `EditorLoading.tsx`：見出し、ラベル付きの入力 3 つ、単語の表、ボタン。
class _EditorLoading extends StatelessWidget {
  const _EditorLoading();

  @override
  Widget build(BuildContext context) {
    return _pageColumn(const Key('skeleton-editor'), [
      _stack(gap: 8, const [
        SkeletonBlock(height: 32, width: 192),
        SkeletonBlock(height: 16, width: 320),
      ]),
      for (var i = 0; i < 3; i++)
        Padding(
          padding: const EdgeInsets.only(top: 24),
          child: KeyedSubtree(
            key: const Key('skeleton-field'),
            child: _stack(gap: 8, const [
              SkeletonBlock(height: 16, width: 96),
              SkeletonBlock(height: 40),
            ]),
          ),
        ),
      const SizedBox(height: 24),
      const SkeletonBlock(height: 160),
      const SizedBox(height: 24),
      const Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          SkeletonBlock(height: 40, width: 112),
          SizedBox(width: 8),
          SkeletonBlock(height: 40, width: 96),
        ],
      ),
    ]);
  }
}

/// そのほか：見出しと行の並び（`LicenseList.tsx` の仮の表示の形）。
class _ListLoading extends StatelessWidget {
  const _ListLoading();

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return _pageColumn(const Key('skeleton-generic'), [
      _stack(gap: 8, const [
        SkeletonBlock(height: 32, width: 192),
        SkeletonBlock(height: 16, width: 320),
      ]),
      const SizedBox(height: 24),
      const Row(
        children: [
          Flexible(child: SkeletonBlock(height: 36, width: 288)),
          SizedBox(width: 12),
          SkeletonBlock(height: 16, width: 96),
        ],
      ),
      const SizedBox(height: 24),
      _Card(
        padding: EdgeInsets.zero,
        radius: TypleRadius.lg,
        child: Column(
          children: [
            for (var i = 0; i < 8; i++) ...[
              if (i > 0) Divider(height: 1, color: c.border),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Flexible(child: SkeletonBlock(height: 16, width: 192)),
                    SizedBox(width: 12),
                    SkeletonBlock(height: 16, width: 64),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    ]);
  }
}
