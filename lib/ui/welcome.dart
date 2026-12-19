import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/preferences.dart';
import '../l10n/app_language.dart';
import '../l10n/strings.dart';
import 'motion.dart';

class WelcomePage extends StatefulWidget {
  const WelcomePage({this.onFinish, super.key});
  final VoidCallback? onFinish;
  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  bool _second = false;
  bool _done = false;
  final _scroll = ScrollController();

  void _page(bool second) {
    setState(() => _second = second);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _finish() async {
    if (_done) return;
    _done = true;
    await context.read<Preferences>().finishSetup();
    if (!mounted) return;
    if (widget.onFinish case final finish?) {
      finish();
    } else {
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<Preferences>();
    final l = context.l10n;
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final wide = MediaQuery.sizeOf(context).width >= 820;
    final time = p.timing(context, 250);
    Widget options(Choice key, String label, List<String> names) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final (i, name) in names.indexed)
              ChoiceChip(
                label: Text(name),
                selected: p.value(key) == i,
                onSelected: (_) => p.select(key, i),
              ),
          ],
        ),
      ],
    );
    final heading = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(end: _second ? 1 : 0),
              duration: time,
              builder: (_, v, child) => CustomPaint(
                painter: _Bloom(c.primaryContainer, v),
                child: SizedBox.square(
                  dimension: wide ? 108 : 74,
                  child: Icon(
                    _second ? Icons.play_arrow_rounded : Icons.waving_hand_rounded,
                    color: c.onPrimaryContainer,
                    size: wide ? 52 : 36,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Flexible(
              child: Text(
                p.tv ? 'Sekiya TV' : 'Sekiya',
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text(
          _second ? l.welcomePlay : l.welcomeTitle,
          style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        Text(
          _second ? l.welcomePlayHelp : l.welcomeHelp,
          style: theme.textTheme.bodyLarge?.copyWith(color: c.onSurfaceVariant, height: 1.55),
        ),
      ],
    );
    final panel = AnimatedSize(
      duration: time,
      alignment: Alignment.topCenter,
      child: Material(
        color: c.surfaceContainerLow,
        borderRadius: BorderRadius.circular(32),
        child: Padding(
          padding: EdgeInsets.all(wide ? 28 : 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!_second) ...[
                options(Choice.language, l.language, [
                  for (final lang in AppLanguage.values) lang.nativeName ?? l.systemDefault,
                ]),
                const SizedBox(height: 22),
                options(Choice.theme, l.themeMode, [
                  p.tv ? l.tvTheme : l.systemDefault,
                  l.lightMode,
                  l.darkMode,
                ]),
              ] else ...[
                for (final (option, title) in [
                  (Option.autoplay, l.autoplay),
                  (Option.autoplayLive, l.liveAutoplay),
                ])
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(title),
                    subtitle: option == Option.autoplay ? Text(l.videoAutoplayHelp) : null,
                    value: p.on(option),
                    onChanged: (v) => p.toggle(option, v),
                  ),
                const SizedBox(height: 15),
                options(Choice.messageBadge, l.messageBadge, [
                  l.alwaysHide,
                  l.badgeDot,
                  l.badgeNumber,
                ]),
              ],
            ],
          ),
        ),
      ),
    );
    return PopScope(
      canPop: !_second && widget.onFinish == null,
      onPopInvokedWithResult: (popped, _) {
        if (popped) return;
        if (_second) {
          _page(false);
        } else {
          _finish();
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: wide ? 1024 : 560),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: wide ? 38 : 20, vertical: 14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        for (var i = 0; i < 2; i++)
                          AnimatedContainer(
                            duration: time,
                            height: 7,
                            width: i == (_second ? 1 : 0) ? 42 : 12,
                            margin: const EdgeInsets.only(right: 5),
                            decoration: BoxDecoration(
                              color: i == (_second ? 1 : 0) ? c.primary : c.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        const Spacer(),
                        TextButton(onPressed: _finish, child: Text(l.welcomeSkip)),
                      ],
                    ),
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          controller: _scroll,
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          child: wide
                              ? Row(
                                  children: [
                                    Expanded(flex: 4, child: heading),
                                    const SizedBox(width: 48),
                                    Expanded(flex: 5, child: panel),
                                  ],
                                )
                              : Column(children: [heading, const SizedBox(height: 26), panel]),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        if (_second)
                          IconButton.outlined(
                            tooltip: l.back,
                            onPressed: () => _page(false),
                            icon: const Icon(Icons.arrow_back_rounded),
                          ),
                        Expanded(
                          child: Center(
                            child: FilledButton.icon(
                              autofocus: p.tv,
                              style: FilledButton.styleFrom(minimumSize: const Size(152, 54)),
                              onPressed: _second ? _finish : () => _page(true),
                              icon: Icon(
                                _second ? Icons.check_rounded : Icons.arrow_forward_rounded,
                              ),
                              label: Text(_second ? l.welcomeDone : l.welcomeNext),
                            ),
                          ),
                        ),
                        if (_second) const SizedBox(width: 48),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Bloom extends CustomPainter {
  _Bloom(this.color, this.t);
  final Color color;
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    final r = size.shortestSide / 2;
    for (var i = 0; i <= 240; i++) {
      final a = i * math.pi / 120;
      final length = r * (.92 + .075 * math.cos(10 * a + t * math.pi));
      final point = Offset(r + length * math.cos(a), r + length * math.sin(a));
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    canvas.drawPath(path..close(), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_Bloom old) => color != old.color || t != old.t;
}
