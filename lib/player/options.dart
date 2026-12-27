import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../data/preferences.dart';
import '../ui/motion.dart';
import '../ui/community.dart';
import '../data/accounts.dart';
import '../domain/content.dart';
import 'bullets.dart';
import 'picture.dart';
import 'playback.dart';
import 'pip_layer.dart';
import 'system_playback.dart';

enum PlayerMenu {
  options,
  speed,
  picture,
  danmaku,
  source;

  String title(BuildContext context) => switch (this) {
    PlayerMenu.options => context.l10n.playbackOptions,
    PlayerMenu.speed => context.l10n.playbackSpeed,
    PlayerMenu.picture => context.l10n.aspectRatio,
    PlayerMenu.danmaku => context.l10n.bulletSettings,
    PlayerMenu.source => context.l10n.playbackSource,
  };
}

String rateLabel(double rate) => rate == rate.roundToDouble() ? '${rate.toInt()}×' : '$rate×';

bool _sidePanel(Size size) => size.width >= 600 && size.width > size.height;

enum PlayerMenuAction { settings, report }

Future<PlayerMenuAction?> showPlayerMenu(
  BuildContext context,
  PlayerMenu menu, {
  PictureFit fit = PictureFit.contain,
  ValueChanged<PictureFit>? onFit,
}) {
  final prefs = context.read<Preferences>();
  final player = context.read<Playback>();
  return showGeneralDialog<PlayerMenuAction>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black54,
    transitionDuration: prefs.timing(context, 220),
    transitionBuilder: (context, animation, _, child) {
      final side = _sidePanel(MediaQuery.sizeOf(context));
      final progress = animation.drive(CurveTween(curve: Curves.easeOutCubic));
      return SlideTransition(
        position: Tween<Offset>(
          begin: side ? const Offset(1, 0) : const Offset(0, 1),
          end: Offset.zero,
        ).animate(progress),
        child: child,
      );
    },
    pageBuilder: (context, _, _) {
      final size = MediaQuery.sizeOf(context);
      final side = _sidePanel(size);
      final theme = Theme.of(context);
      final scheme = theme.brightness == Brightness.dark
          ? theme.colorScheme
          : ColorScheme.fromSeed(seedColor: theme.colorScheme.primary, brightness: Brightness.dark);
      return Align(
        alignment: side ? Alignment.centerRight : Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: side ? (size.width * .45).clamp(304.0, prefs.tv ? 480.0 : 396.0) : 540,
            minHeight: side ? size.height : 0,
            maxHeight: side ? size.height : size.height * .78,
          ),
          child: Theme(
            data: ThemeData(
              colorScheme: scheme,
              fontFamily: prefs.font,
              focusColor: prefs.tv ? scheme.primary.withValues(alpha: .36) : null,
            ),
            child: Material(
              key: ValueKey(side ? 'player-side-sheet' : 'player-bottom-sheet'),
              color: scheme.surfaceContainerHigh,
              borderRadius: side
                  ? const BorderRadius.horizontal(left: Radius.circular(20))
                  : const BorderRadius.vertical(top: Radius.circular(24)),
              clipBehavior: Clip.antiAlias,
              child: SafeArea(
                left: !side,
                top: side,
                child: ChangeNotifierProvider.value(
                  value: player,
                  child: _MenuContent(menu: menu, initialFit: fit, onFit: onFit),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _MenuContent extends StatefulWidget {
  const _MenuContent({required this.menu, required this.initialFit, required this.onFit});

  final PlayerMenu menu;
  final PictureFit initialFit;
  final ValueChanged<PictureFit>? onFit;

  @override
  State<_MenuContent> createState() => _MenuContentState();
}

class _MenuContentState extends State<_MenuContent> {
  late PictureFit _fit = widget.initialFit;
  static const _rates = [.5, .75, 1.0, 1.25, 1.5, 1.75, 2.0, 2.5, 3.0];

  void _selected() {
    if (widget.menu != PlayerMenu.options) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final menu = widget.menu;
    final all = menu == PlayerMenu.options;
    final p = context.read<Playback>();
    context.select<Playback, Record>(
      (p) => (
        p.details,
        p.line,
        p.audioOnly,
        p.rate,
        p.ready,
        p.loading,
        p.error,
        p.controller?.value.size,
      ),
    );
    final prefs = context.watch<Preferences>();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final sources = p.details?.sources.keys ?? const <String>[];
    final danmaku = prefs.on(Option.danmaku);
    final system = context.watch<SystemPlayback?>();
    Widget heading(PlayerMenu section) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
      child: Text(
        section.title(context),
        style: theme.textTheme.labelLarge?.copyWith(color: colors.onSurfaceVariant),
      ),
    );
    Widget choices(List<Widget> children) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Wrap(spacing: 8, runSpacing: 3, children: children),
    );
    Widget choice(String label, bool selected, VoidCallback action) => ChoiceChip(
      label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      selected: selected,
      showCheckmark: false,
      selectedColor: colors.primary.withValues(alpha: .24),
      backgroundColor: Colors.white10,
      autofocus: prefs.tv && !all && menu != PlayerMenu.danmaku && selected,
      side: prefs.tv
          ? WidgetStateBorderSide.resolveWith(
              (states) => BorderSide(
                width: 2,
                color: states.contains(WidgetState.focused) ? colors.onSurface : Colors.transparent,
              ),
            )
          : BorderSide.none,
      labelStyle: TextStyle(
        fontSize: prefs.tv ? 17 : null,
        color: selected ? colors.primary : colors.onSurface,
        fontWeight: FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      onSelected: context.touchChange((_) => action()),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 8, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  menu.title(context),
                  style: theme.textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                tooltip: context.l10n.closePanel,
                autofocus: prefs.tv && (p.loading || all && sources.isEmpty),
                icon: const Icon(Icons.close_rounded),
                onPressed: context.touchAction(() => Navigator.pop(context)),
              ),
            ],
          ),
        ),
        Flexible(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 16),
            shrinkWrap: true,
            children: [
              if (all &&
                  p.canToggleListening &&
                  !p.audioOnly &&
                  !prefs.on(Option.playerListenButton))
                ListTile(
                  leading: const Icon(Icons.headphones_rounded),
                  title: Text(context.l10n.listenToVideo),
                  enabled: !p.loading,
                  onTap: context.touchAction(() {
                    Navigator.pop(context);
                    unawaited(p.toggleListening());
                  }),
                ),
              if (all && system != null && SystemPlayback.supported) ...[
                if (system.supportsPip &&
                    p.ready &&
                    !p.audioOnly &&
                    !p.controller!.value.size.isEmpty)
                  ListTile(
                    key: const ValueKey('menu-pip'),
                    leading: const Icon(Icons.picture_in_picture_alt_rounded),
                    title: Text(context.l10n.systemPip),
                    onTap: context.touchAction(() {
                      Navigator.pop(context);
                      unawaited(enterSystemPip(context));
                    }),
                  ),
                SwitchListTile(
                  key: const ValueKey('menu-background-audio'),
                  secondary: const Icon(Icons.headphones_rounded),
                  title: Text(context.l10n.backgroundAudio),
                  subtitle: system.audioFailed
                      ? Text(context.l10n.backgroundAudioFailed)
                      : SystemPlayback.android && p.audioOnly
                      ? Text(context.l10n.backgroundAudioHelp)
                      : null,
                  value: prefs.on(Option.backgroundAudio),
                  onChanged: context.touchChange(
                    (value) => prefs.toggle(Option.backgroundAudio, value),
                  ),
                ),
              ],
              if ((all || menu == PlayerMenu.source) && sources.isNotEmpty) ...[
                if (all) heading(PlayerMenu.source),
                for (final name in sources)
                  ListTile(
                    dense: !prefs.tv,
                    autofocus:
                        prefs.tv &&
                        (p.line == name || !sources.contains(p.line) && name == sources.first),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                    enabled: !p.loading,
                    selected: p.line == name,
                    leading: Icon(
                      name == Playable.audioSource
                          ? Icons.headphones_rounded
                          : Icons.video_settings_rounded,
                    ),
                    title: Text(
                      context.l10n.source(name),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: name == p.line ? const Icon(Icons.check_rounded) : null,
                    onTap: !p.loading
                        ? context.touchAction(() {
                            Navigator.pop(context);
                            if (name != p.line || p.error != null) unawaited(p.changeLine(name));
                          }, TouchStrength.selection)
                        : null,
                  ),
              ],
              if ((all || menu == PlayerMenu.speed) && p.ready && !p.live) ...[
                if (all) heading(PlayerMenu.speed),
                choices([
                  for (final rate in _rates)
                    choice(rateLabel(rate), p.rate == rate, () {
                      unawaited(p.setRate(rate));
                      _selected();
                    }),
                ]),
              ],
              if ((all || menu == PlayerMenu.picture) &&
                  p.ready &&
                  !p.audioOnly &&
                  widget.onFit != null) ...[
                if (all) heading(PlayerMenu.picture),
                choices([
                  for (final fit in PictureFit.values)
                    choice(fit.label(context), _fit == fit, () {
                      widget.onFit!(fit);
                      setState(() => _fit = fit);
                      _selected();
                    }),
                ]),
              ],
              if (menu == PlayerMenu.danmaku) ...[
                SwitchListTile(
                  autofocus: prefs.tv,
                  title: Text(context.l10n.showBullets),
                  value: danmaku,
                  onChanged: context.touchChange((value) => prefs.toggle(Option.danmaku, value)),
                ),
                for (final (option, label) in [
                  (Option.merge, context.l10n.mergeBullets),
                  (Option.colorBullets, context.l10n.coloredBullets),
                ])
                  SwitchListTile(
                    title: Text(label),
                    value: prefs.on(option),
                    onChanged: context.touchChange((value) => prefs.toggle(option, value)),
                  ),
                if (p.bullets.any((b) => (int.tryParse(b.id ?? '') ?? 0) > 0))
                  ListTile(
                    leading: const Icon(Icons.flag_outlined),
                    title: Text(context.l10n.bulletReports),
                    onTap: () async {
                      final rows = filterBullets(
                        p.bullets,
                        filter: prefs.filter,
                        merge: false,
                      ).where((b) => (int.tryParse(b.id ?? '') ?? 0) > 0).toList();
                      final id = await showDialog<String>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: Text(ctx.l10n.bulletReportHint),
                          content: SizedBox(
                            width: 480,
                            height: 360,
                            child: ListView.builder(
                              itemCount: rows.length,
                              itemBuilder: (_, i) {
                                final row = rows[i];
                                return ListTile(
                                  leading: Text(
                                    Duration(milliseconds: row.at).toString().split('.').first,
                                  ),
                                  title: Text(row.text),
                                  onTap: () => Navigator.pop(ctx, row.id),
                                );
                              },
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: Text(ctx.l10n.cancel),
                            ),
                          ],
                        ),
                      );
                      if (id != null && context.mounted) {
                        await reportContent(context, ReportKind.bullet, id);
                      }
                    },
                  ),
                for (final (option, title, values) in [
                  (Choice.bulletArea, context.l10n.bulletArea, [25, 50, 75, 100]),
                  (Choice.bulletOpacity, context.l10n.opacity, [30, 50, 70, 90, 100]),
                  (Choice.bulletSize, context.l10n.bulletSize, [14, 18, 24, 30]),
                ]) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                    child: Text(title, style: theme.textTheme.labelLarge),
                  ),
                  choices([
                    for (final value in values)
                      choice(
                        option == Choice.bulletSize ? '$value' : '$value%',
                        prefs.value(option) == value,
                        () => prefs.select(option, value),
                      ),
                  ]),
                ],
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                  child: Text(context.l10n.bulletFont, style: theme.textTheme.labelLarge),
                ),
                choices([
                  for (final (index, font) in [
                    context.l10n.defaultFont,
                    context.l10n.serif,
                    context.l10n.monospace,
                  ].indexed)
                    choice(
                      font,
                      prefs.value(Choice.bulletFont) == index,
                      () => prefs.select(Choice.bulletFont, index),
                    ),
                ]),
              ],
              if (all) ...[
                const SizedBox(height: 12),
                const Divider(color: Colors.white12, height: 1),
                if (p.ready) const _VolumeSlider(),
                if (!p.live && !p.local && !p.audioOnly)
                  SwitchListTile(
                    secondary: const Icon(Icons.subtitles_outlined),
                    title: Text(context.l10n.showBullets),
                    value: danmaku,
                    onChanged: context.touchChange((value) => prefs.toggle(Option.danmaku, value)),
                  ),
                if (!p.local && p.item?.kind == Kind.video)
                  ListTile(
                    leading: const Icon(Icons.flag_outlined),
                    title: Text(context.l10n.reportContent),
                    onTap: context.touchAction(
                      () => Navigator.pop(context, PlayerMenuAction.report),
                    ),
                  ),
                ListTile(
                  leading: const Icon(Icons.settings_outlined),
                  title: Text(context.l10n.moreSettings),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: context.touchAction(
                    () => Navigator.pop(context, PlayerMenuAction.settings),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _VolumeSlider extends StatelessWidget {
  const _VolumeSlider();

  @override
  Widget build(BuildContext context) {
    final volume = context.select<Playback, double>((p) => p.controller?.value.volume ?? 1);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 20, 0),
      child: Row(
        children: [
          Icon(volume == 0 ? Icons.volume_off_rounded : Icons.volume_up_rounded),
          Expanded(
            child: Semantics(
              label: context.l10n.playerVolume,
              child: Slider(value: volume, onChanged: context.read<Playback>().volume),
            ),
          ),
          Text('${(volume * 100).round()}%', style: Theme.of(context).textTheme.labelMedium),
        ],
      ),
    );
  }
}
