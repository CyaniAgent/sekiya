import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/accounts.dart';
import '../data/preferences.dart';
import '../l10n/app_language.dart';
import '../l10n/strings.dart';
import 'core.dart';
import 'login.dart';
import 'motion.dart';

class WelcomePage extends StatefulWidget {
  const WelcomePage({this.onFinish, super.key});
  final VoidCallback? onFinish;
  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

enum _Step { appearance, playback, account }

class _WelcomePageState extends State<WelcomePage> {
  _Step _step = _Step.appearance;
  bool _done = false;
  final _scroll = ScrollController();

  void _page(int direction) {
    setState(() => _step = _Step.values[_step.index + direction]);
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
    final maxWidth = wide ? 1024.0 : 560.0;
    final side = wide ? 38.0 : 20.0;
    final time = p.timing(context, 250);
    final first = _step == _Step.appearance;
    final last = _step == _Step.account;
    final (title, help, icon) = switch (_step) {
      _Step.appearance => (l.welcomeTitle, l.welcomeHelp, Icons.waving_hand_rounded),
      _Step.playback => (l.welcomePlay, l.welcomePlayHelp, Icons.play_arrow_rounded),
      _Step.account => (l.welcomeAccount, l.welcomeAccountHelp, Icons.account_circle_outlined),
    };
    Widget toggle(Option option, String label, {String? description}) => SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      subtitle: description == null ? null : Text(description),
      value: p.on(option),
      onChanged: context.touchChange((value) => p.toggle(option, value)),
    );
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
                onSelected: context.touchChange((_) => p.select(key, i)),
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
              tween: Tween(end: _step.index.toDouble()),
              duration: time,
              builder: (_, v, child) => CustomPaint(
                painter: _Bloom(c.primaryContainer, v),
                child: SizedBox.square(
                  dimension: wide ? 108 : 74,
                  child: Icon(icon, color: c.onPrimaryContainer, size: wide ? 52 : 36),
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
        Text(title, style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Text(
          help,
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
              if (first) ...[
                options(Choice.language, l.language, [
                  for (final lang in AppLanguage.values) lang.nativeName ?? l.systemDefault,
                ]),
                const SizedBox(height: 22),
                options(Choice.theme, l.themeMode, [
                  p.tv ? l.tvTheme : l.systemDefault,
                  l.lightMode,
                  l.darkMode,
                ]),
                toggle(Option.dynamicColor, l.dynamicColor),
                const SizedBox(height: 15),
                options(Choice.motionStyle, l.motionStyle, [
                  l.heroTransitions,
                  l.pageTransitions,
                  l.reduceMotion,
                ]),
                if (!p.tv) ...[
                  toggle(Option.haptics, l.haptics),
                  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
                    toggle(
                      Option.predictiveBack,
                      l.predictiveBack,
                      description: l.predictiveBackHelp,
                    ),
                ],
              ] else if (_step == _Step.playback) ...[
                toggle(Option.autoplay, l.autoplay, description: l.videoAutoplayHelp),
                toggle(Option.autoplayLive, l.liveAutoplay),
                const SizedBox(height: 15),
                options(Choice.messageBadge, l.messageBadge, [
                  l.alwaysHide,
                  l.badgeDot,
                  l.badgeNumber,
                ]),
                if (!p.tv) ...[
                  const SizedBox(height: 15),
                  options(Choice.back, l.backFromVideo, [
                    l.miniWhenPlaying,
                    l.alwaysStop,
                    l.alwaysMini,
                  ]),
                ],
                toggle(Option.hideSensitivePosts, l.hideSensitivePosts),
              ] else ...[
                const _SetupAccounts(),
                const Divider(),
                toggle(
                  Option.signInLiveTogether,
                  l.signInLiveTogether,
                  description: l.signInLiveTogetherHelp,
                ),
                toggle(
                  Option.followLiveAccount,
                  l.followLiveAccount,
                  description: l.followLiveAccountHelp,
                ),
              ],
            ],
          ),
        ),
      ),
    );
    return PopScope(
      canPop: first && widget.onFinish == null,
      onPopInvokedWithResult: (popped, _) {
        if (popped) return;
        if (!first) {
          _page(-1);
        } else {
          _finish();
        }
      },
      child: Scaffold(
        // Login status snackbars belong above the navigation buttons.
        bottomNavigationBar: SafeArea(
          top: false,
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Padding(
                padding: EdgeInsets.fromLTRB(side, 0, side, 14),
                child: Row(
                  children: [
                    if (!first)
                      IconButton.outlined(
                        tooltip: l.back,
                        onPressed: context.touchAction(() => _page(-1)),
                        icon: const Icon(Icons.arrow_back_rounded),
                      ),
                    Expanded(
                      child: Center(
                        heightFactor: 1,
                        child: FilledButton.icon(
                          autofocus: p.tv,
                          style: FilledButton.styleFrom(minimumSize: const Size(152, 54)),
                          onPressed: context.touchAction(last ? _finish : () => _page(1)),
                          icon: Icon(last ? Icons.check_rounded : Icons.arrow_forward_rounded),
                          label: Text(last ? l.welcomeDone : l.welcomeNext),
                        ),
                      ),
                    ),
                    if (!first) const SizedBox(width: 48),
                  ],
                ),
              ),
            ),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Padding(
                padding: EdgeInsets.fromLTRB(side, 14, side, 0),
                child: Column(
                  children: [
                    Row(
                      children: [
                        for (final step in _Step.values)
                          AnimatedContainer(
                            duration: time,
                            height: 7,
                            width: step == _step ? 42 : 12,
                            margin: const EdgeInsets.only(right: 5),
                            decoration: BoxDecoration(
                              color: step.index <= _step.index
                                  ? c.primary
                                  : c.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        const Spacer(),
                        TextButton(
                          onPressed: context.touchAction(_finish),
                          child: Text(l.welcomeSkip),
                        ),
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

class _SetupAccounts extends StatelessWidget {
  const _SetupAccounts();

  @override
  Widget build(BuildContext context) {
    final accounts = context.watch<Accounts>();
    final l = context.l10n;
    Widget signedIn(Site site, Identity account) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Avatar(account.avatar, size: 40),
      title: Text(account.name.isEmpty ? site.label : account.name),
      subtitle: Text('${site.label} · ${l.accountNumber(account.uid)}'),
      trailing: const Icon(Icons.check_circle_outline_rounded),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (accounts.profile(Site.main) case final main?)
          signedIn(Site.main, main)
        else
          FilledButton.icon(
            onPressed: context.touchAction(accounts.busy(Site.main) ? null : () => signIn(context)),
            icon: const Icon(Icons.login_rounded),
            label: Text(l.loginMain),
          ),
        if (accounts.profile(Site.live) case final live?)
          signedIn(Site.live, live)
        else
          const LiveAccountTile(),
      ],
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
