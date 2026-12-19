import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../domain/content.dart';
import '../data/preferences.dart';
import '../player/mini.dart';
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

class IconAction extends StatelessWidget {
  const IconAction(
    this.icon,
    this.label,
    this.onPressed, {
    this.active = false,
    this.hint,
    this.visual,
    super.key,
  });
  final IconData icon;
  final String label;
  final String? hint;
  final Widget? visual;
  final VoidCallback? onPressed;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final button = TextButton(
      style: TextButton.styleFrom(
        foregroundColor: active ? colors.primary : colors.onSurfaceVariant,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: Theme.of(context).textTheme.bodySmall,
      ),
      onPressed: onPressed,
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
    if (detail == null || detail.isEmpty || detail == label || onPressed == null) {
      return button;
    }
    return Tooltip(message: detail, child: button);
  }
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
                  onPressed: onTap,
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
    final backup = ColoredBox(
      color: c.surfaceContainerHighest,
      child: Center(child: Icon(icon, color: c.onSurfaceVariant)),
    );
    if (webUri(url) == null) return backup;
    return Image.network(
      url,
      width: width,
      fit: fit,
      excludeFromSemantics: true,
      cacheWidth: full
          ? null
          : ((width ?? 250) * MediaQuery.devicePixelRatioOf(context)).ceil().clamp(48, 1200),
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
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(context.l10n.cancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(action)),
        ],
      ),
    ) ??
    false;

Future<String?> inputText(
  BuildContext context,
  String title, {
  String initial = '',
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
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(context.l10n.cancel)),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: Text(context.l10n.ok),
          ),
        ],
      ),
    );
  } finally {
    WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
  }
}
