import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../ui/core.dart';
import 'playback.dart';
import 'system_playback.dart';

/// Keep the Navigator and the details tab mounted at their normal dimensions.
/// Only the current decoder's texture is painted in the compact system window.
class PipLayer extends StatefulWidget {
  const PipLayer({required this.child, super.key});
  final Widget child;

  @override
  State<PipLayer> createState() => _PipLayerState();
}

class _PipLayerState extends State<PipLayer> {
  MediaQueryData? _normal;

  @override
  Widget build(BuildContext context) {
    final system = context.watch<SystemPlayback>();
    final media = MediaQuery.of(context);
    final pip = system.pip;
    if (!pip) _normal = media;
    final normal = _normal ?? media;
    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(
          offstage: pip,
          child: TickerMode(
            enabled: !pip,
            child: ExcludeFocus(
              excluding: pip,
              child: OverflowBox(
                alignment: Alignment.topLeft,
                minWidth: normal.size.width,
                maxWidth: normal.size.width,
                minHeight: normal.size.height,
                maxHeight: normal.size.height,
                child: MediaQuery(data: normal, child: widget.child),
              ),
            ),
          ),
        ),
        if (pip)
          ChangeNotifierProvider.value(
            value: system.player,
            child: const _PipWindow(key: ValueKey('system-pip-window')),
          ),
      ],
    );
  }
}

class _PipWindow extends StatefulWidget {
  const _PipWindow({super.key});
  @override
  State<_PipWindow> createState() => _PipWindowState();
}

class _PipWindowState extends State<_PipWindow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final system = context.read<SystemPlayback>();
    final p = context.read<Playback>();
    context.select<Playback, Record>(
      (p) => (p.controller, p.ready, p.playing, p.error, p.controller?.value.size),
    );
    final engine = p.controller;
    final desktop = SystemPlayback.desktop;
    final l = context.l10n;
    final picture = Material(
      color: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (engine != null && p.ready)
            Center(
              child: AspectRatio(aspectRatio: engine.value.aspectRatio, child: engine.view()),
            )
          else if (p.error != null)
            Center(
              child: Text(l.issue(p.error!), style: const TextStyle(color: Colors.white)),
            )
          else
            const Center(child: CircularProgressIndicator(color: Colors.white)),
          if (desktop) ...[
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: (_) => system.dragPip(),
              onDoubleTap: system.exitPip,
              onTap: p.toggle,
            ),
            if (_hover || !p.playing)
              Align(
                alignment: Alignment.topRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton.filled(
                      tooltip: p.playing ? l.pause : l.play,
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black54,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: p.toggle,
                      icon: Icon(p.playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
                    ),
                    IconButton.filled(
                      key: const ValueKey('exit-pip'),
                      tooltip: l.exitPip,
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black54,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: system.exitPip,
                      icon: const Icon(Icons.open_in_full_rounded, size: 18),
                    ),
                  ],
                ),
              ),
            Align(
              alignment: Alignment.bottomRight,
              child: MouseRegion(
                cursor: SystemMouseCursors.resizeDownRight,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanStart: (_) => system.dragPip(resize: true),
                  child: SizedBox.square(
                    dimension: 30,
                    child: Icon(
                      Icons.south_east,
                      size: 16,
                      color: _hover ? Colors.white : Colors.transparent,
                      semanticLabel: l.resizePip,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
    if (!desktop) return picture;
    return Focus(
      autofocus: true,
      onKeyEvent: (_, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        if (event.logicalKey == LogicalKeyboardKey.escape) {
          system.exitPip();
        } else if (event.logicalKey == LogicalKeyboardKey.space) {
          p.toggle();
        } else {
          return KeyEventResult.ignored;
        }
        return KeyEventResult.handled;
      },
      child: MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: picture,
      ),
    );
  }
}

Future<void> enterSystemPip(BuildContext context) async {
  final p = context.read<Playback>();
  final system = context.read<SystemPlayback>();
  if (!await system.enterPip(p) && context.mounted) {
    toast(
      context,
      SystemPlayback.desktop ? context.l10n.desktopPipFailed : context.l10n.systemPipFailed,
    );
  }
}
