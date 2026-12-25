import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../data/preferences.dart';
import '../ui/motion.dart';
import 'picture.dart';
import 'playback.dart';
import 'watch.dart';

class MiniPlayerLayer extends StatelessWidget {
  const MiniPlayerLayer({required this.child, this.bottom = 16, super.key});
  final Widget child;
  final double bottom;

  @override
  Widget build(BuildContext context) {
    if (context.read<Preferences>().tv) return child;
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        MiniPlayer(bottom: bottom),
      ],
    );
  }
}

class MiniPlayer extends StatefulWidget {
  const MiniPlayer({required this.bottom, super.key});
  final double bottom;
  @override
  State<MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState extends State<MiniPlayer> {
  Offset? _offset;
  bool _snapping = false;
  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<Preferences>();
    final (mini, _, ratio, engine) = context.select<Playback, (bool, bool, double?, Object?)>(
      (p) => (
        p.mini,
        p.mini && p.playing,
        p.mini ? p.controller?.value.aspectRatio : null,
        p.ready ? p.controller : null,
      ),
    );
    final route = ModalRoute.of(context);
    final visible = mini && route?.isCurrent == true;
    if (engine == null || !visible && !prefs.flies(context, Option.heroMini)) {
      return const SizedBox.shrink();
    }
    final playback = context.read<Playback>();
    final ctrl = playback.controller!;
    final size = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);
    final width = (size.width * prefs.value(Choice.miniWidth) / 100)
        .clamp(150.0, 480.0)
        .clamp(0.0, size.width);
    final height = width * 9 / 16;
    final maxX = (size.width - width - padding.right - 8).clamp(0.0, size.width);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final maxY = (size.height - height - padding.bottom - keyboard - 8).clamp(0.0, size.height);
    final corner = prefs.value(Choice.miniCorner);
    final position =
        _offset ??
        Offset(
          corner.isEven ? maxX : padding.left + 8,
          corner < 2 ? maxY - widget.bottom : padding.top + 8,
        );
    final x = position.dx.clamp(padding.left.clamp(0.0, maxX), maxX);
    final y = position.dy.clamp(padding.top.clamp(0.0, maxY), maxY);
    void restore() => watch(context, playback.item!);
    final tap = prefs.on(Option.miniOnTap);
    final frame = ColoredBox(
      color: Colors.black,
      child: playback.audioOnly
          ? AudioArtwork(playback.item?.cover ?? '')
          : Center(
              child: AspectRatio(aspectRatio: ratio ?? ctrl.value.aspectRatio, child: ctrl.view()),
            ),
    );
    return AnimatedPositioned(
      duration: _snapping ? prefs.timing(context, 205) : Duration.zero,
      curve: Curves.easeOutCubic,
      left: x,
      top: y,
      width: width,
      height: height,
      child: SharedVisual(
        tag: (identityHashCode(route), engine),
        option: Option.heroMini,
        shuttle: frame,
        radius: 16,
        child: !visible
            ? const SizedBox.expand()
            : Material(
                color: Colors.black,
                elevation: 10,
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: GestureDetector(
                  onTap: context.touchAction(
                    tap ? restore : playback.toggle,
                    tap ? TouchStrength.light : TouchStrength.medium,
                  ),
                  onPanStart: (_) => setState(() => _snapping = false),
                  onPanUpdate: (event) => setState(() => _offset = Offset(x, y) + event.delta),
                  onPanEnd: prefs.on(Option.snapMini)
                      ? (_) => setState(() {
                          _snapping = true;
                          _offset = Offset(x < maxX / 2 ? padding.left + 8 : maxX, y);
                        })
                      : null,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      frame,
                      Align(
                        alignment: Alignment.topRight,
                        child: IconButton.filled(
                          tooltip: context.l10n.closeMini,
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.black54,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: context.touchAction(playback.stop, TouchStrength.medium),
                          icon: const Icon(Icons.close_rounded, size: 18),
                        ),
                      ),
                      Align(
                        alignment: Alignment.bottomLeft,
                        child: IconButton.filled(
                          tooltip: tap
                              ? (playback.playing ? context.l10n.pause : context.l10n.play)
                              : context.l10n.restorePlayer,
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.black54,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: context.touchAction(
                            tap ? playback.toggle : restore,
                            tap ? TouchStrength.medium : TouchStrength.light,
                          ),
                          icon: Icon(
                            tap
                                ? (playback.playing ? Icons.pause : Icons.play_arrow)
                                : Icons.open_in_full,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
