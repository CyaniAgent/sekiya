import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/preferences.dart';
import '../domain/content.dart';
import '../l10n/strings.dart';
import '../ui/core.dart';
import '../ui/motion.dart';
import 'options.dart';
import 'picture.dart';
import 'playback.dart';
import 'system_playback.dart';

/// Shares the watch route's decoder and keeps the reading pane offstage.
class ListeningPage extends StatelessWidget {
  const ListeningPage({required this.item, required this.onBack, super.key});

  final Entry item;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final player = context.read<Playback>();
    final labels = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (ready, rate) = context.select<Playback, (bool, double)>((p) => (p.ready, p.rate));
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.mediaPlay): () => player.setPlaying(true),
        const SingleActivator(LogicalKeyboardKey.mediaPause): () => player.setPlaying(false),
        const SingleActivator(LogicalKeyboardKey.mediaPlayPause): () =>
            player.setPlaying(!player.wantsPlayback),
        const SingleActivator(LogicalKeyboardKey.mediaRewind): () => player.skip(-1),
        const SingleActivator(LogicalKeyboardKey.mediaFastForward): () => player.skip(1),
        const SingleActivator(LogicalKeyboardKey.escape): onBack,
      },
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.alphaBlend(colors.primaryContainer.withValues(alpha: .65), colors.surface),
              colors.surface,
              colors.surfaceContainer,
            ],
          ),
        ),
        child: SafeArea(
          minimum: const EdgeInsets.symmetric(horizontal: 8),
          child: Column(
            children: [
              Row(
                children: [
                  BackButton(onPressed: onBack),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      labels.listenToVideo,
                      style: theme.textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Tooltip(
                    message: labels.playbackSpeed,
                    child: TextButton.icon(
                      onPressed: ready
                          ? context.touchAction(() => showPlayerMenu(context, PlayerMenu.speed))
                          : null,
                      icon: const Icon(Icons.speed_rounded),
                      label: Text(rateLabel(rate)),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final wide = box.maxWidth >= 540 && box.maxWidth > box.maxHeight;
                    final width = math.min(box.maxWidth - 32, wide ? 1060.0 : 480.0);
                    final art = _Cover(item.cover);
                    final controls = _Controls(item);
                    return SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: box.maxHeight),
                        child: Center(
                          child: SizedBox(
                            width: width,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: wide
                                  ? Row(
                                      children: [
                                        Expanded(child: art),
                                        SizedBox(width: width * .06),
                                        Expanded(child: controls),
                                      ],
                                    )
                                  : Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        ConstrainedBox(
                                          constraints: BoxConstraints(
                                            maxHeight: math.max(
                                              116,
                                              math.min(box.maxHeight * .46, box.maxHeight - 366),
                                            ),
                                          ),
                                          child: art,
                                        ),
                                        const SizedBox(height: 20),
                                        controls,
                                      ],
                                    ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover(this.url);
  final String url;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AspectRatio(
      key: const ValueKey('audio-artwork'),
      aspectRatio: 1.36,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: FractionallySizedBox(
              heightFactor: .94,
              child: AspectRatio(
                aspectRatio: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        colors.surface,
                        colors.surface,
                        colors.tertiaryContainer,
                        colors.tertiaryContainer,
                        colors.onPrimaryContainer,
                        colors.primary,
                        colors.onPrimaryContainer,
                      ],
                      stops: const [0, .06, .06, .4, .4, .77, 1],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: .8,
              heightFactor: 1,
              child: Material(
                elevation: 6,
                shadowColor: colors.shadow.withValues(alpha: .32),
                borderRadius: BorderRadius.circular(28),
                clipBehavior: Clip.antiAlias,
                color: colors.primaryContainer,
                child: url.isEmpty
                    ? Icon(Icons.headphones_rounded, size: 72, color: colors.onPrimaryContainer)
                    : Photo(url, width: 450, icon: Icons.headphones_rounded),
              ),
            ),
          ),
          const _ListeningStatus(),
        ],
      ),
    );
  }
}

class _ListeningStatus extends StatelessWidget {
  const _ListeningStatus();

  @override
  Widget build(BuildContext context) {
    final failed = context.select<Playback, bool>((p) => p.error != null);
    if (!failed) return const PlayerStatus();
    return Material(
      color: Colors.black87,
      borderRadius: BorderRadius.circular(28),
      child: const PlayerStatus(),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls(this.item);
  final Entry item;

  @override
  Widget build(BuildContext context) {
    final p = context.read<Playback>();
    context.select<Playback, Record>(
      (p) => (
        p.ready,
        p.loading,
        p.wantsPlayback,
        p.canToggleListening,
        p.line,
        p.notice,
        p.controller?.value.isCompleted,
      ),
    );
    final labels = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final step = context.select<Preferences, int>((s) => s.value(Choice.seek));
    final failed = context.select<SystemPlayback?, bool>((s) => s?.audioFailed ?? false);
    final status = p.line == Playable.audioSource || p.local
        ? labels.source(p.line)
        : labels.listenUsingVideo;
    final pause = p.wantsPlayback;
    final ended = p.controller?.value.isCompleted == true;
    final enabled = p.ready && !p.loading;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          item.title,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        if (item.author.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            item.author,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium?.copyWith(color: colors.primary),
          ),
        ],
        const SizedBox(height: 12),
        const _Timeline(),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            IconButton.filledTonal(
              tooltip: labels.skipBack(step),
              onPressed: enabled ? context.touchAction(() => p.skip(-1)) : null,
              icon: const Icon(Icons.fast_rewind_rounded, size: 30),
            ),
            IconButton.filled(
              key: const ValueKey('listen-play'),
              autofocus: true,
              tooltip: ended
                  ? labels.replay
                  : pause
                  ? labels.pause
                  : labels.play,
              style: IconButton.styleFrom(minimumSize: const Size(80, 72)),
              onPressed: p.ready || p.loading
                  ? context.touchAction(() => p.setPlaying(!pause), TouchStrength.medium)
                  : null,
              icon: Icon(
                ended
                    ? Icons.replay_rounded
                    : pause
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
                size: 42,
              ),
            ),
            IconButton.filledTonal(
              tooltip: labels.skipAhead(step),
              onPressed: enabled ? context.touchAction(() => p.skip(1)) : null,
              icon: const Icon(Icons.fast_forward_rounded, size: 30),
            ),
          ],
        ),
        const SizedBox(height: 18),
        if (p.canToggleListening)
          Tooltip(
            message: labels.backToVideo,
            child: TextButton.icon(
              key: const ValueKey('player-toggle-audio'),
              onPressed: enabled ? context.touchAction(p.toggleListening) : null,
              icon: const Icon(Icons.ondemand_video_rounded),
              label: Text(labels.backToVideo),
            ),
          ),
        Text(
          failed
              ? labels.backgroundAudioFailed
              : p.notice != null
              ? labels.issue(p.notice!)
              : status,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _Timeline extends StatefulWidget {
  const _Timeline();
  @override
  State<_Timeline> createState() => _TimelineState();
}

class _TimelineState extends State<_Timeline> {
  double? _drag;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<Playback>();
    final total = p.duration.inMilliseconds.toDouble();
    final end = math.max(1.0, total);
    if (!p.ready || total <= 0) _drag = null;
    final position = (_drag ?? p.position.inMilliseconds.toDouble()).clamp(0.0, end);
    final buffered = p.controller?.value.buffered.lastOrNull?.end.inMilliseconds.toDouble();
    final style = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        children: [
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              trackShape: const GappedSliderTrackShape(),
              trackGap: 6,
              thumbShape: const HandleThumbShape(),
              thumbSize: const WidgetStatePropertyAll(Size(4, 26)),
              trackHeight: 8,
            ),
            child: Slider(
              key: const ValueKey('player-timeline'),
              max: end,
              value: position,
              secondaryTrackValue: buffered?.clamp(position, end),
              semanticFormatterCallback: (value) => durationLabel(value ~/ 1000),
              onChanged: p.ready && total > 0 ? (value) => setState(() => _drag = value) : null,
              onChangeEnd: (value) {
                setState(() => _drag = null);
                p.seek(Duration(milliseconds: value.round()));
              },
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(durationLabel(position ~/ 1000), style: style),
              Text(durationLabel(total ~/ 1000), style: style),
            ],
          ),
        ],
      ),
    );
  }
}
