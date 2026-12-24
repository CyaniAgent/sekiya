import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../domain/content.dart';
import '../data/preferences.dart';
import 'core.dart';
import 'image_cache.dart';
import 'image_export.dart';
import 'motion.dart';

class PhotoLink extends StatelessWidget {
  const PhotoLink(this.url, {required this.ratio, super.key});
  final String url;
  final double ratio;
  @override
  Widget build(BuildContext context) {
    final group = origin(context, 'photo');
    return InkWell(
      onTap: context.touchAction(() => openPhotos(context, [url], group: group)),
      child: AspectRatio(
        aspectRatio: ratio,
        child: CoverOrigin(
          url,
          tag: (group, 0, url),
          option: Option.heroGallery,
          radius: 0,
          fit: BoxFit.contain,
          child: Photo(url, fit: BoxFit.contain),
        ),
      ),
    );
  }
}

Future<void> openPhotos(
  BuildContext context,
  List<String> urls, {
  int index = 0,
  Object? group,
  Object? firstTag,
  int? visible,
  ValueChanged<int>? onChanged,
  List<String> previews = const [],
}) async {
  if (urls.isEmpty || index < 0 || index >= urls.length) return;
  final indices = [
    for (int i = 0; i < urls.length; i++)
      if (webUri(urls[i]) != null) i,
  ];
  final start = indices.indexOf(index);
  if (start == -1) return;
  await Navigator.of(context).push<void>(
    ContentRoute<void>(
      context,
      media: true,
      builder: (_) => GalleryPage(
        [for (final i in indices) urls[i]],
        start: start,
        previews: [for (final i in indices) i < previews.length ? previews[i] : ''],
        tags: [
          for (final i in indices)
            if (i == 0 && firstTag != null)
              firstTag
            else if (group == null || i >= (visible ?? urls.length))
              null
            else
              (group, i, urls[i]),
        ],
        onChanged: (i) => onChanged?.call(indices[i]),
      ),
    ),
  );
}

class GalleryPage extends StatefulWidget {
  const GalleryPage(
    this.urls, {
    this.start = 0,
    this.previews = const [],
    this.tags = const [],
    this.onChanged,
    super.key,
  });
  final List<String> urls, previews;
  final int start;
  final List<Object?> tags;
  final ValueChanged<int>? onChanged;
  @override
  State<GalleryPage> createState() => _GalleryPageState();
}

class _GalleryPageState extends State<GalleryPage> {
  late final _pages = PageController(initialPage: widget.start);
  late int _page = widget.start;
  late bool _show = context.read<Preferences>().on(Option.galleryTools);
  bool _zoomed = false;
  double _drag = 0;
  bool _dragging = false;
  int _pointers = 0;
  bool _saving = false;

  void _resetDrag() => setState(() {
    _dragging = false;
    _drag = 0;
  });

  void _finish(DragEndDetails details) {
    if (_dragging &&
        !_zoomed &&
        (_drag > MediaQuery.sizeOf(context).height * .16 ||
            _drag > 32 && (details.primaryVelocity ?? 0) > 720)) {
      Navigator.maybePop(context);
    } else {
      _resetDrag();
    }
  }

  final _zoom = <int, TransformationController>{};
  Offset? _tap;

  TransformationController _transform(int i) => _zoom.putIfAbsent(i, () {
    final transform = TransformationController();
    transform.addListener(() {
      if (!mounted || _page != i) return;
      final zoomed = transform.value.getMaxScaleOnAxis() > 1.001;
      if (_zoomed != zoomed) setState(() => _zoomed = zoomed);
    });
    return transform;
  });

  @override
  void dispose() {
    _pages.dispose();
    for (final t in _zoom.values) {
      t.dispose();
    }
    super.dispose();
  }

  void _go(int delta) {
    final next = _page + delta;
    if (next < 0 || next >= widget.urls.length) return;
    final duration = context.read<Preferences>().timing(context, 205);
    if (duration == Duration.zero) {
      _pages.jumpToPage(next);
    } else {
      _pages.animateToPage(next, duration: duration, curve: Curves.easeOut);
    }
  }

  void _scale(double value, [Offset? point]) {
    final zoom = value.clamp(1.0, 6.0);
    final size = MediaQuery.sizeOf(context);
    final center = point ?? size.center(Offset.zero);
    final transform = _transform(_page);
    final anchor = transform.toScene(center);
    final matrix = Matrix4.identity()
      ..setEntry(0, 0, zoom)
      ..setEntry(1, 1, zoom)
      ..setEntry(0, 3, (center.dx - anchor.dx * zoom).clamp(size.width * (1 - zoom), 0))
      ..setEntry(1, 3, (center.dy - anchor.dy * zoom).clamp(size.height * (1 - zoom), 0));
    transform.value = matrix;
  }

  Future<void> _saveImage(BuildContext button) async {
    final url = widget.urls[_page];
    final box = button.findRenderObject();
    final anchor = box is RenderBox && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
    setState(() => _saving = true);
    try {
      final saved = await exportImage(url, anchor: anchor);
      if (mounted && saved) toast(context, context.l10n.imageSaved);
    } catch (_) {
      if (mounted) toast(context, context.l10n.imageExportFailed);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.urls.length;
    final prefs = context.watch<Preferences>();
    final shelf = context.watch<Shelf>();
    final url = widget.urls[_page];
    final saved = shelf.hasImage(url), sticker = shelf.hasImage(url, sticker: true);
    void toggle({bool sticker = false}) {
      if (!shelf.toggleImage(url, sticker: sticker)) toast(context, context.l10n.imageNotReusable);
    }

    final canDrag = !prefs.tv && prefs.on(Option.swipeClose) && !_zoomed;
    final reduced = MediaQuery.disableAnimationsOf(context);
    double scale() => _transform(_page).value.getMaxScaleOnAxis();
    final wide = MediaQuery.sizeOf(context).width >= 620;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _go(-1),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () => _go(1),
        const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.maybePop(context),
        const SingleActivator(LogicalKeyboardKey.equal): () => _scale(scale() + 1),
        const SingleActivator(LogicalKeyboardKey.minus): () => _scale(scale() - 1),
        const SingleActivator(LogicalKeyboardKey.digit0): () => _scale(1),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: Colors.black,
          body: IconButtonTheme(
            data: IconButtonThemeData(
              style: IconButton.styleFrom(
                foregroundColor: Colors.white,
                disabledForegroundColor: Colors.white38,
                backgroundColor: Colors.black45,
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Listener(
                  onPointerDown: (_) {
                    if (++_pointers > 1 && _dragging) _resetDrag();
                  },
                  onPointerUp: (_) => _pointers--,
                  onPointerCancel: (_) => _pointers--,
                  child: GestureDetector(
                    onVerticalDragStart: canDrag
                        ? (_) {
                            if (_pointers == 1) _dragging = true;
                          }
                        : null,
                    onVerticalDragUpdate: canDrag
                        ? (d) {
                            if (!_dragging || _pointers != 1) return;
                            setState(() => _drag = (_drag + d.delta.dy).clamp(0, double.infinity));
                          }
                        : null,
                    onVerticalDragEnd: canDrag ? _finish : null,
                    onVerticalDragCancel: canDrag ? _resetDrag : null,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: reduced ? 0 : _drag),
                      duration: _dragging ? Duration.zero : prefs.timing(context, 180),
                      curve: Curves.easeOutCubic,
                      builder: (context, offset, child) => Transform.translate(
                        offset: Offset(0, offset),
                        child: Transform.scale(
                          scale: 1 - (offset / 1000).clamp(0, .24),
                          child: child,
                        ),
                      ),
                      child: PageView.builder(
                        controller: _pages,
                        physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
                        itemCount: count,
                        onPageChanged: (v) {
                          final old = _page;
                          setState(() {
                            _page = v;
                            _zoomed = false;
                            _show = prefs.on(Option.galleryTools);
                          });
                          widget.onChanged?.call(v);
                          _zoom[old]?.value = Matrix4.identity();
                        },
                        itemBuilder: (context, i) => GestureDetector(
                          onTap: () => setState(() => _show = !_show),
                          onDoubleTapDown: (e) => _tap = e.localPosition,
                          onDoubleTap: () =>
                              _scale(_zoomed ? 1 : prefs.value(Choice.zoomFactor) / 100, _tap),
                          child: InteractiveViewer(
                            transformationController: _transform(i),
                            maxScale: 6,
                            panEnabled: _zoomed,
                            child: SharedVisual(
                              option: Option.heroGallery,
                              tag: i == _page && i < widget.tags.length ? widget.tags[i] : null,
                              keep: true,
                              child: FullPhoto(
                                widget.urls[i],
                                preview: i < widget.previews.length ? widget.previews[i] : '',
                                label: context.l10n.imageIndex(i + 1, count),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (_show && _drag == 0)
                  SafeArea(
                    minimum: const EdgeInsets.all(12),
                    child: Stack(
                      children: [
                        Align(
                          alignment: Alignment.topLeft,
                          child: IconButton(
                            tooltip: context.l10n.closeImage,
                            onPressed: () => Navigator.maybePop(context),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ),
                        Align(
                          alignment: Alignment.topCenter,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              '${_page + 1} / $count',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                shadows: [Shadow(blurRadius: 6)],
                              ),
                            ),
                          ),
                        ),
                        Align(
                          alignment: AlignmentDirectional.topEnd,
                          child: PopupMenuButton<int>(
                            tooltip: context.l10n.imageActions,
                            onOpened: context.touch,
                            color: Theme.of(context).colorScheme.surfaceContainer,
                            icon: const Icon(Icons.more_vert_rounded, color: Colors.white),
                            itemBuilder: (context) => [
                              PopupMenuItem(
                                value: 0,
                                enabled: !_saving,
                                child: Text(context.l10n.download),
                              ),
                              PopupMenuItem(
                                value: 1,
                                child: Text(
                                  saved ? context.l10n.removeImage : context.l10n.saveImage,
                                ),
                              ),
                              PopupMenuItem(
                                value: 2,
                                child: Text(
                                  sticker ? context.l10n.removeSticker : context.l10n.saveSticker,
                                ),
                              ),
                            ],
                            onSelected: context.touchChange((action) {
                              switch (action) {
                                case 0:
                                  _saveImage(context);
                                case 1:
                                  toggle();
                                case 2:
                                  toggle(sticker: true);
                              }
                            }),
                          ),
                        ),
                        if (count > 1)
                          for (final step in [-1, 1])
                            if (_page + step >= 0 && _page + step < count)
                              Align(
                                alignment: Alignment(step.toDouble(), 0),
                                child: IconButton(
                                  tooltip: step < 0
                                      ? context.l10n.previousImage
                                      : context.l10n.nextImage,
                                  onPressed: context.touchAction(() => _go(step)),
                                  icon: Icon(
                                    step < 0 ? Icons.chevron_left : Icons.chevron_right,
                                    size: wide ? 32 : 23,
                                  ),
                                ),
                              ),
                        Align(
                          alignment: Alignment.bottomCenter,
                          child: Material(
                            color: Colors.black54,
                            shape: const StadiumBorder(),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: context.l10n.zoomOut,
                                  onPressed: context.touchAction(
                                    _zoomed
                                        ? () => _scale(
                                            _transform(_page).value.getMaxScaleOnAxis() - 1,
                                          )
                                        : null,
                                  ),
                                  icon: const Icon(Icons.remove),
                                ),
                                IconButton(
                                  tooltip: context.l10n.fitWindow,
                                  onPressed: context.touchAction(() => _scale(1)),
                                  icon: const Icon(Icons.fit_screen_outlined),
                                ),
                                IconButton(
                                  tooltip: context.l10n.zoomIn,
                                  onPressed: context.touchAction(
                                    () => _scale(_transform(_page).value.getMaxScaleOnAxis() + 1),
                                  ),
                                  icon: const Icon(Icons.add),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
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

class FullPhoto extends StatefulWidget {
  const FullPhoto(this.url, {required this.label, this.preview = '', super.key});
  final String url, label, preview;
  @override
  State<FullPhoto> createState() => _FullPhotoState();
}

class _FullPhotoState extends State<FullPhoto> {
  int _attempt = 0;
  @override
  Widget build(BuildContext context) {
    final hasPreview = widget.preview != widget.url && webUri(widget.preview) != null;
    final cacheOnDisk = context.select<Preferences, bool>(
      (prefs) => prefs.on(Option.diskImageCache),
    );
    Widget pending({bool failed = false}) => Stack(
      fit: StackFit.expand,
      children: [
        if (hasPreview)
          Image(
            key: ValueKey(imageCacheKey(widget.preview)),
            image: networkImageProvider(widget.preview, cacheOnDisk: cacheOnDisk),
            fit: BoxFit.contain,
            excludeFromSemantics: true,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
        if (failed)
          Align(
            alignment: const Alignment(0, .58),
            child: FilledButton.tonalIcon(
              onPressed: () => setState(() => _attempt++),
              icon: const Icon(Icons.refresh_rounded),
              label: Text(context.l10n.retryOriginal),
            ),
          )
        else
          const Align(
            alignment: Alignment.bottomCenter,
            child: LinearProgressIndicator(minHeight: 2),
          ),
      ],
    );
    if (webUri(widget.url) == null) return Center(child: Text(context.l10n.noImages));
    return Image(
      image: networkImageProvider(widget.url, cacheOnDisk: cacheOnDisk),
      key: ValueKey((imageCacheKey(widget.url), _attempt)),
      fit: BoxFit.contain,
      semanticLabel: widget.label,
      gaplessPlayback: true,
      frameBuilder: (_, child, frame, _) => frame == null ? pending() : child,
      errorBuilder: (_, _, _) => pending(failed: true),
    );
  }
}
