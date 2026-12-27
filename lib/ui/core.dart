import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../domain/content.dart';
import '../data/preferences.dart';
import '../player/mini.dart';
import 'image_cache.dart';
import 'motion.dart';

Future<T?> openPage<T>(BuildContext context, Widget child) =>
    Navigator.of(context)
        .push<T>(ContentRoute<T>(context, builder: (_) => MiniPlayerLayer(child: child)));

void toast(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..removeCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(text), duration: const Duration(seconds: 3), persist: false),
    );
}

Future<T?> showActionSheet<T>(
  BuildContext context, {
  required String title,
  required List<(T, IconData, String)> actions,
  TouchStrength strength = TouchStrength.medium,
}) {
  context.touch(strength);
  return showModalBottomSheet<T>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheet) => SafeArea(
      child: ListView(
        primary: false,
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 12),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(title, style: Theme.of(sheet).textTheme.titleMedium),
          ),
          for (final (value, icon, label) in actions)
            ListTile(
              leading: Icon(icon),
              title: Text(label),
              onTap: sheet.touchAction(() => Navigator.pop(sheet, value)),
            ),
        ],
      ),
    ),
  );
}

class IconAction extends StatelessWidget {
  const IconAction(
    this.icon,
    this.label,
    this.onPressed, {
    this.active = false,
    this.hint,
    this.visual,
    this.onLongPress,
    this.strength = TouchStrength.selection,
    super.key,
  });
  final IconData icon;
  final String label;
  final String? hint;
  final Widget? visual;
  final VoidCallback? onPressed, onLongPress;
  final bool active;
  final TouchStrength strength;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final action = onPressed;
    final button = TextButton(
      style: TextButton.styleFrom(
        enableFeedback: false,
        foregroundColor: active ? colors.primary : colors.onSurfaceVariant,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: Theme.of(context).textTheme.bodySmall,
      ),
      onPressed: context.touchAction(action, strength),
      onLongPress: context.touchAction(onLongPress, TouchStrength.medium),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          visual ?? Icon(icon, size: 24),
          const SizedBox(height: 5),
          if (label.contains(' '))
            Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center)
          else
            FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1)),
        ],
      ),
    );
    final detail = hint;
    if (detail == null || detail.isEmpty) return button;
    // Keep the tooltip's child mounted while this action is pending.
    return Tooltip(
      message: detail,
      excludeFromSemantics: detail == label,
      enableFeedback: false,
      child: button,
    );
  }
}

/// A compact progress track used for upload and download status. The filled
/// portion has a gentle wave so long-running tasks feel more alive without
/// adding another control to the page.
class WaveProgressIndicator extends StatelessWidget {
  const WaveProgressIndicator({this.value, this.height = 7, super.key});

  final double? value;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      height: height,
      child: CustomPaint(
        painter: _WaveProgressPainter(
          value: value,
          background: colors.surfaceContainerHighest,
          foreground: colors.primary,
        ),
      ),
    );
  }
}

class _WaveProgressPainter extends CustomPainter {
  const _WaveProgressPainter({
    required this.value,
    required this.background,
    required this.foreground,
  });

  final double? value;
  final Color background, foreground;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(size.height / 2);
    final track = RRect.fromRectAndRadius(Offset.zero & size, radius);
    canvas.drawRRect(track, Paint()..color = background);
    final fraction = (value ?? .34).clamp(.02, 1.0);
    canvas.save();
    canvas.clipRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, size.width * fraction, size.height), radius),
    );
    final path = Path()..moveTo(0, size.height);
    for (double x = 0; x <= size.width; x += 2) {
      final wave = math.sin(x / math.max(size.width, 1) * math.pi * 4) * size.height * .18;
      path.lineTo(x, size.height * .36 + wave);
    }
    path
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = foreground);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_WaveProgressPainter oldDelegate) =>
      oldDelegate.value != value ||
      oldDelegate.background != background ||
      oldDelegate.foreground != foreground;
}

class StatusPanel extends StatelessWidget {
  const StatusPanel(
    this.text, {
    this.icon = Icons.inbox_outlined,
    this.onTap,
    this.action,
    this.autofocus = false,
    this.detail,
    super.key,
  });
  final String text;
  final String? action;
  final bool autofocus;
  final String? detail;
  final IconData icon;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return Center(
      child: SingleChildScrollView(
        primary: false,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: c.secondaryContainer,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Icon(icon, size: 32, color: c.onSecondaryContainer),
                ),
              ),
              const SizedBox(height: 16),
              Text(text, style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
              if (detail case final message?) ...[
                const SizedBox(height: 6),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(color: c.onSurfaceVariant),
                ),
              ],
              if (onTap != null) ...[
                const SizedBox(height: 16),
                FilledButton.tonal(
                  autofocus: autofocus,
                  onPressed: context.touchAction(onTap),
                  child: Text(action ?? context.l10n.retry),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class Photo extends StatelessWidget {
  const Photo(
    this.url, {
    this.fit = BoxFit.cover,
    this.width,
    this.icon = Icons.image_outlined,
    this.full = false,
    this.onError,
    super.key,
  });
  final String url;
  final BoxFit fit;
  final double? width;
  final IconData icon;
  final bool full;
  final VoidCallback? onError;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final cacheOnDisk = context.select<Preferences, bool>(
      (prefs) => prefs.on(Option.diskImageCache),
    );
    final backup = ColoredBox(
      color: c.surfaceContainerHighest,
      child: Center(child: Icon(icon, color: c.onSurfaceVariant)),
    );
    if (webUri(url) == null) return backup;
    final cacheWidth = full
        ? null
        : imageCacheWidth(width ?? 250, MediaQuery.devicePixelRatioOf(context));
    return Image(
      key: ValueKey(imageCacheKey(url)),
      image: networkImageProvider(url, cacheOnDisk: cacheOnDisk, cacheWidth: cacheWidth),
      width: width,
      fit: fit,
      excludeFromSemantics: true,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) {
        onError?.call();
        return backup;
      },
      frameBuilder: (_, child, frame, sync) => frame == null ? backup : child,
    );
  }
}

class Avatar extends StatelessWidget {
  const Avatar(this.url, {this.size = 36, this.tag, this.destination = false, super.key});
  final Object? tag;
  final bool destination;
  final String url;
  final double size;
  @override
  Widget build(BuildContext context) => SharedVisual(
    tag: tag,
    option: Option.heroMember,
    shuttle: destination
        ? null
        : ClipOval(
            child: Photo(url, width: size, icon: Icons.person_outline_rounded),
          ),
    child: SizedBox.square(
      dimension: size,
      child: ClipOval(
        child: Photo(url, width: size, icon: Icons.person_outline_rounded),
      ),
    ),
  );
}

Future<bool> confirm(BuildContext context, String title, String action, {String? body}) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: body == null ? null : Text(body),
        actions: [
          TextButton(
            onPressed: ctx.touchAction(() => Navigator.pop(ctx, false)),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: ctx.touchAction(() => Navigator.pop(ctx, true), TouchStrength.medium),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

Future<String?> inputText(
  BuildContext context,
  String title, {
  String initial = '',
  String? hint,
  int max = 500,
}) async {
  final controller = TextEditingController(text: initial);
  try {
    return await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 1,
          maxLines: 5,
          maxLength: max,
          decoration: InputDecoration(helperText: hint, helperMaxLines: 3),
        ),
        actions: [
          TextButton(
            onPressed: ctx.touchAction(() => Navigator.pop(ctx)),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: ctx.touchAction(
              () => Navigator.pop(ctx, controller.text.trim()),
              TouchStrength.medium,
            ),
            child: Text(context.l10n.ok),
          ),
        ],
      ),
    );
  } finally {
    WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
  }
}
