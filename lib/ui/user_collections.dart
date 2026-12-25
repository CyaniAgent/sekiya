import 'package:material_ui/material_ui.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';
import 'package:provider/provider.dart';

import '../data/library.dart';
import '../data/mapping.dart';
import '../data/preferences.dart';
import '../domain/content.dart';
import '../l10n/strings.dart';
import 'browse.dart';
import 'cards.dart';
import 'core.dart';
import 'motion.dart';
import 'timeline.dart';

class CollectionNames extends StatelessWidget {
  const CollectionNames(
    this.uid, {
    required this.names,
    required this.video,
    required this.nested,
    super.key,
  });
  final String uid;
  final List<String> names;
  final bool video, nested;

  @override
  Widget build(BuildContext context) => CustomScrollView(
    primary: nested,
    physics: const AlwaysScrollableScrollPhysics(),
    key: PageStorageKey((uid, video)),
    slivers: [
      if (nested)
        SliverOverlapInjector(handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context)),
      SliverList.builder(
        itemCount: names.length,
        itemBuilder: (context, index) => ListTile(
          leading: const Icon(Icons.video_library_outlined),
          title: Text(names[index], maxLines: 2, overflow: TextOverflow.ellipsis),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: context.touchAction(
            () => openPage<void>(context, CollectionPage(uid, names[index], video: video)),
          ),
        ),
      ),
    ],
  );
}

class CollectionPage extends StatefulWidget {
  const CollectionPage(this.uid, this.name, {required this.video, super.key});
  final String uid, name;
  final bool video;

  @override
  State<CollectionPage> createState() => _CollectionPageState();
}

class _CollectionPageState extends State<CollectionPage> {
  final _token = OttohubCancellationToken();
  final _items = <String, Entry>{};
  int _offset = 0;
  bool _more = true, _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _token.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (_busy || !_more) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final page = await context.read<Library>().collectionItems(
        widget.uid,
        widget.name,
        _offset,
        video: widget.video,
        token: _token,
      );
      if (!mounted) return;
      for (final item in page.entries) {
        _items[item.key] = item;
      }
      _more = page.more && page.next > _offset;
      _offset = page.next;
    } catch (error) {
      if (mounted) _error = errorText(error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rules = context.watch<Shelf>().rules;
    final items = _items.values.where((item) => !rules.blocks(item)).toList();
    return Scaffold(
      appBar: AppBar(title: Text(widget.name)),
      body: SafeArea(
        child: ListView.builder(
          itemCount: items.length + 1,
          itemBuilder: (context, index) {
            if (index == items.length) {
              if (_busy) return const Center(child: CircularProgressIndicator());
              if (_error case final error?) {
                return StatusPanel(
                  context.l10n.issue(error),
                  action: context.l10n.retry,
                  onTap: _load,
                );
              }
              if (_more) {
                return Center(
                  child: TextButton(
                    onPressed: context.touchAction(_load),
                    child: Text(context.l10n.loadMore),
                  ),
                );
              }
              return items.isEmpty ? StatusPanel(context.l10n.noContent) : const SizedBox.shrink();
            }
            final item = items[index];
            void open(Object? tag) => openEntry(context, item, tag: tag);
            return widget.video ? EntryRow(item, open: open) : TimelineTile(item, open: open);
          },
        ),
      ),
    );
  }
}

class VideoCollectionLink extends StatefulWidget {
  const VideoCollectionLink(this.item, {super.key});
  final Entry item;

  @override
  State<VideoCollectionLink> createState() => _VideoCollectionLinkState();
}

class _VideoCollectionLinkState extends State<VideoCollectionLink> {
  final _token = OttohubCancellationToken();
  late final _name = context.read<Library>().videoCollection(widget.item.id, _token);

  @override
  void dispose() {
    _token.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<String?>(
    future: _name,
    builder: (context, snapshot) {
      final name = snapshot.data;
      if (name == null || widget.item.uid.isEmpty) return const SizedBox.shrink();
      return ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.video_library_outlined),
        title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(context.l10n.videoCollections),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: context.touchAction(
          () => openPage<void>(context, CollectionPage(widget.item.uid, name, video: true)),
        ),
      );
    },
  );
}
