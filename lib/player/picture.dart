import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../data/preferences.dart';
import '../ui/core.dart';
import '../ui/motion.dart';
import 'bullets.dart';
import 'engine.dart';
import 'playback.dart';

enum PictureFit {
  contain(BoxFit.contain),
  cover(BoxFit.cover),
  stretch(BoxFit.fill),
  wide(BoxFit.fill, 16 / 9),
  classic(BoxFit.fill, 4 / 3);

  const PictureFit(this.fit, [this.ratio]);
  String label(BuildContext context) => switch (this) {
    contain => context.l10n.fitInside,
    cover => context.l10n.cropFill,
    stretch => context.l10n.stretch,
    wide => '16:9',
    classic => '4:3',
  };
  final BoxFit fit;
  final double? ratio;
}

/// Native video, cover and danmaku have independent update frequencies.
/// Only the video plane is cropped or stretched.
class PlayerPicture extends StatelessWidget {
  const PlayerPicture(this.fit, {super.key});

  final PictureFit fit;

  @override
  Widget build(BuildContext context) {
    if (context.select<Playback, bool>((p) => p.audioOnly)) {
      return AudioArtwork(context.select<Playback, String>((p) => p.item?.cover ?? ''));
    }
    final (engine, size, cover, dim, bullets) = context
        .select<Playback, (PlaybackEngine?, Size?, String, bool, bool)>(
          (p) => (
            p.ready ? p.controller : null,
            p.controller?.value.size,
            !p.ready || !p.firstFrameReady || !p.playing && p.position == Duration.zero
                ? p.item?.cover ?? ''
                : '',
            p.error != null,
            p.ready && p.bullets.isNotEmpty,
          ),
        );
    final prefs = context.watch<Preferences>();
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (engine != null) _VideoPlane(size: size, fit: fit, child: engine.view()),
          AnimatedSwitcher(
            duration: prefs.timing(context, 160),
            layoutBuilder: (active, old) =>
                Stack(fit: StackFit.expand, children: [...old, ?active]),
            child: cover.isEmpty
                ? null
                : Opacity(
                    key: ValueKey(cover),
                    opacity: dim ? .32 : 1,
                    child: Photo(cover, fit: BoxFit.contain),
                  ),
          ),
          if (bullets && prefs.on(Option.danmaku)) const _Danmaku(),
        ],
      ),
    );
  }
}

class AudioArtwork extends StatelessWidget {
  const AudioArtwork(this.cover, {super.key});
  final String cover;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      key: const ValueKey('audio-artwork'),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(scheme.primary.withValues(alpha: .48), Colors.black),
            Colors.black,
          ],
        ),
      ),
      child: Semantics(
        label: context.l10n.listenToVideo,
        child: cover.isEmpty
            ? const Center(child: Icon(Icons.headphones_rounded, size: 54, color: Colors.white70))
            : Photo(cover, fit: BoxFit.contain, icon: Icons.headphones_rounded),
      ),
    );
  }
}

class _VideoPlane extends StatelessWidget {
  const _VideoPlane({required this.size, required this.fit, required this.child});

  final Size? size;
  final PictureFit fit;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final source = switch (size) {
      final Size s when !s.isEmpty && s.isFinite => s,
      _ => const Size(16, 9),
    };
    // Both engines receive a surface with the native aspect ratio. This also
    // works when the renderer itself letterboxes its texture.
    return LayoutBuilder(
      builder: (context, box) {
        final target = fit.ratio;
        final area = target == null
            ? box.biggest
            : applyBoxFit(BoxFit.contain, Size(target, 1), box.biggest).destination;
        return Center(
          child: SizedBox.fromSize(
            size: area,
            child: FittedBox(
              key: const ValueKey('player-picture'),
              fit: fit.fit,
              clipBehavior: Clip.hardEdge,
              child: SizedBox.fromSize(size: source, child: child),
            ),
          ),
        );
      },
    );
  }
}

class _Danmaku extends StatelessWidget {
  const _Danmaku();

  @override
  Widget build(BuildContext context) {
    final p = context.watch<Playback>();
    return BulletOverlay(
      p.bullets,
      p.position,
      p.playing && p.controller?.value.isBuffering != true,
      p.rate,
    );
  }
}

class PlayerStatus extends StatelessWidget {
  const PlayerStatus({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.read<Playback>();
    context.select<Playback, Record>(
      (p) => (p.error, p.alternateLine, p.loading, p.waitingForMedia),
    );
    final error = p.error;
    if (error == null) {
      return p.loading || p.waitingForMedia
          ? const _Buffering(key: ValueKey('player-buffering'))
          : const SizedBox.shrink();
    }
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              context.l10n.issue(error),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 6),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              children: [
                FilledButton.tonalIcon(
                  key: const ValueKey('player-reload'),
                  onPressed: p.item == null ? null : () => p.start(p.item!, refresh: true),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(context.l10n.reload),
                ),
                if (p.alternateLine case final String next)
                  TextButton(
                    key: const ValueKey('player-switch-line'),
                    onPressed: () => p.changeLine(next),
                    child: Text(
                      context.l10n.switchSource(context.l10n.source(next)),
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Short seeks and normal progress updates do not need an overlay.
class _Buffering extends StatefulWidget {
  const _Buffering({super.key});

  @override
  State<_Buffering> createState() => _BufferingState();
}

class _BufferingState extends State<_Buffering> {
  late final Timer _delay;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _delay = Timer(const Duration(milliseconds: 600), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  void dispose() {
    _delay.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();
    return const PlayerLoadingIndicator();
  }
}

class PlayerLoadingIndicator extends StatelessWidget {
  const PlayerLoadingIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<Preferences>();
    final colors = Theme.of(context).colorScheme;
    return IgnorePointer(
      child: Center(
        child: LoadingIndicator.contained(
          constraints: const BoxConstraints.tightFor(width: 48, height: 48),
          value: prefs.timing(context, 100) == Duration.zero ? 0 : null,
          color: colors.onPrimaryContainer,
          containerColor: colors.primaryContainer,
        ),
      ),
    );
  }
}
