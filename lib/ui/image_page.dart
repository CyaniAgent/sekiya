import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../data/library.dart';
import '../data/preferences.dart';
import '../domain/content.dart';
import 'core.dart';
import 'split.dart';
import 'motion.dart';
import 'gallery.dart';
import 'share.dart';
import 'inline_body.dart';
import 'member.dart';

class ImagePage extends StatefulWidget {
  const ImagePage(this.item, {this.tag, super.key});
  final Object? tag;
  final Entry item;
  @override
  State<ImagePage> createState() => _ImagePageState();
}

class _ImagePageState extends State<ImagePage> {
  late Future<Entry> _detail = context.read<Library>().imageDetail(widget.item.id);
  final _pages = PageController();
  int index = 0;
  final _gallery = Object();
  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _jump(int to) {
    final duration = context.read<Preferences>().timing(context, 230);
    if (duration == Duration.zero) {
      _pages.jumpToPage(to);
    } else {
      _pages.animateToPage(to, duration: duration, curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        actions: [ShareButton(widget.item)],
        title: SelectionArea(
          child: Text(
            widget.item.title.isEmpty ? context.l10n.artDetails : widget.item.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
      body: SafeArea(
        child: FutureBuilder<Entry>(
          future: _detail,
          builder: (context, snapshot) {
            final item = snapshot.data ?? widget.item;
            final images = item.attachments.isNotEmpty ? item.attachments : [item.cover];
            final page = index.clamp(0, images.length - 1);
            final previews = item.previews.isNotEmpty ? item.previews : [widget.item.cover];
            void show(int i) => openPhotos(
              context,
              images,
              index: i,
              previews: previews,
              group: _gallery,
              firstTag: widget.tag,
              onChanged: (value) {
                if (mounted && _pages.hasClients && value != index) _pages.jumpToPage(value);
              },
            );
            final viewer = Column(
              children: [
                Expanded(
                  child: PageView.builder(
                    controller: _pages,
                    itemCount: images.length,
                    onPageChanged: (value) => setState(() => index = value),
                    itemBuilder: (_, i) => InteractiveViewer(
                      key: ValueKey((images[i], i)),
                      maxScale: 5,
                      child: Semantics(
                        label: context.l10n.artIndex(i + 1),
                        image: true,
                        child: GestureDetector(
                          onTap: () => show(i),
                          child: SharedVisual(
                            option: Option.heroGallery,
                            tag: i == page
                                ? (i == 0 && widget.tag != null
                                      ? widget.tag
                                      : (_gallery, i, images[i]))
                                : null,
                            keep: true,
                            child: FullPhoto(
                              images[i],
                              label: context.l10n.artIndex(i + 1),
                              preview: i < previews.length ? previews[i] : "",
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (snapshot.connectionState == ConnectionState.waiting)
                  const WaveProgressIndicator(value: null, height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (images.length > 1)
                      IconButton(
                        tooltip: context.l10n.previousImage,
                        onPressed: page > 0 ? () => _jump(page - 1) : null,
                        icon: const Icon(Icons.chevron_left_rounded),
                      ),
                    if (images.length > 1)
                      Flexible(
                        child: Text(
                          '${page + 1} / ${images.length}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge,
                        ),
                      ),
                    if (images.length > 1)
                      IconButton(
                        tooltip: context.l10n.nextImage,
                        onPressed: page + 1 < images.length ? () => _jump(page + 1) : null,
                        icon: const Icon(Icons.chevron_right_rounded),
                      ),
                    if (images[page].isNotEmpty)
                      IconButton(
                        tooltip: context.l10n.fullscreenGallery,
                        icon: const Icon(Icons.fullscreen_rounded),
                        onPressed: () => show(page),
                      ),
                  ],
                ),
              ],
            );
            final info = SingleChildScrollView(
              primary: false,
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (snapshot.hasError)
                    TextButton.icon(
                      onPressed: () => setState(
                        () => _detail = context.read<Library>().imageDetail(widget.item.id),
                      ),
                      icon: const Icon(Icons.refresh_rounded),
                      label: Text(context.l10n.reloadOriginal),
                    ),
                  if (item.title.trim().isNotEmpty &&
                      (item.title != widget.item.title || item.title.characters.length > 16))
                    SelectableText(item.title, style: theme.textTheme.titleMedium),
                  if (item.author.isNotEmpty)
                    ListTile(
                      leading: Avatar(item.avatar, size: 38, tag: origin(context, item.uid)),
                      title: Text(item.author, maxLines: 1, overflow: TextOverflow.ellipsis),
                      contentPadding: EdgeInsets.zero,
                      subtitle: item.when.isEmpty ? null : Text(context.l10n.dateText(item.when)),
                      trailing: item.uid.isEmpty ? null : const Icon(Icons.chevron_right_rounded),
                      onTap: item.uid.isEmpty
                          ? null
                          : () => openMember(
                              context,
                              item.uid,
                              item.author,
                              item.avatar,
                              tag: origin(context, item.uid),
                            ),
                    ),
                  if (item.description.isNotEmpty)
                    InlineBody(
                      item.description,
                      style: theme.textTheme.bodyMedium?.copyWith(height: 1.55),
                    ),
                ],
              ),
            );
            return LayoutBuilder(
              builder: (context, box) {
                final wide = box.maxWidth >= 820 || box.maxWidth >= 580 && box.maxHeight < 420;
                return wide
                    ? SplitView(
                        ratio: Choice.imageSplit,
                        minLeft: 300,
                        minRight: 236,
                        left: viewer,
                        right: Align(alignment: Alignment.topCenter, child: info),
                      )
                    : Column(
                        children: [
                          Expanded(child: viewer),
                          ConstrainedBox(
                            constraints: BoxConstraints(maxHeight: box.maxHeight * .32),
                            child: info,
                          ),
                        ],
                      );
              },
            );
          },
        ),
      ),
    );
  }
}
