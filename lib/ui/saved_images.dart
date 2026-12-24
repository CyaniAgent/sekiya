import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/preferences.dart';
import '../l10n/strings.dart';
import 'core.dart';
import 'gallery.dart';
import 'motion.dart';

class SavedImagesPage extends StatelessWidget {
  const SavedImagesPage({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.savedImages),
        bottom: TabBar(
          onTap: (_) => context.touch(),
          tabs: [
            Tab(text: context.l10n.imagesAndArt),
            Tab(text: context.l10n.stickers),
          ],
        ),
      ),
      body: const SafeArea(
        child: TouchTabPages(children: [_SavedImageGrid(), _SavedImageGrid(stickers: true)]),
      ),
    ),
  );
}

class StickerPicker extends StatelessWidget {
  const StickerPicker({required this.onSelected, super.key});

  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => _SavedImageGrid(stickers: true, onSelected: onSelected);
}

class _SavedImageGrid extends StatelessWidget {
  const _SavedImageGrid({this.stickers = false, this.onSelected});
  final bool stickers;
  final ValueChanged<String>? onSelected;

  @override
  Widget build(BuildContext context) {
    final urls = context.watch<Shelf>().imageLinks(stickers: stickers);
    if (urls.isEmpty) {
      return StatusPanel(stickers ? context.l10n.noStickers : context.l10n.noSavedImages);
    }
    return GridView.builder(
      primary: false,
      padding: const EdgeInsets.all(12),
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: stickers ? 120 : 180,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: urls.length,
      itemBuilder: (context, index) => Material(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: context.touchAction(
            onSelected == null
                ? () => openPhotos(context, urls, index: index)
                : () => onSelected!(urls[index]),
            TouchStrength.selection,
          ),
          child: Semantics(
            label: context.l10n.imageIndex(index + 1, urls.length),
            child: Photo(urls[index], fit: BoxFit.contain),
          ),
        ),
      ),
    );
  }
}
