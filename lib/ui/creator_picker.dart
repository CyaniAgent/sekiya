part of 'following.dart';

class _CreatorPicker extends StatefulWidget {
  const _CreatorPicker({
    required this.owner,
    required this.selected,
    required this.authors,
    required this.offset,
    required this.more,
    required this.onPage,
  });
  final String owner, selected;
  final List<Entry> authors;
  final bool more;
  final int offset;
  final void Function(List<Entry>, int, bool) onPage;
  @override
  State<_CreatorPicker> createState() => _CreatorPickerState();
}

class _CreatorPickerState extends State<_CreatorPicker> {
  String _query = '';
  late int _offset = widget.offset;
  late bool _more = widget.more;
  late final _authors = {for (final e in widget.authors) e.id: e};
  OttohubCancellationToken? _token;
  bool _failed = false;
  bool _closing = false;

  @override
  void dispose() {
    _token?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (_token != null || !_more) return;
    final token = _token = OttohubCancellationToken();
    setState(() => _failed = false);
    try {
      final result = await context.read<Library>().creators(widget.owner, _offset, token);
      if (!mounted || token.isCancelled) return;
      final count = _authors.length;
      for (final e in result.entries) {
        _authors[e.id] = e;
      }
      _more = result.more && _authors.length > count && result.next > _offset;
      _offset = result.next;
      widget.onPage(result.entries, _offset, _more);
    } on Exception {
      _failed = true;
    } finally {
      if (mounted) setState(() => _token = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final active = context.select<Accounts, String>((a) => a.owner) == widget.owner;
    if (!active) {
      _token?.cancel();
      if (!_closing) {
        _closing = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && ModalRoute.isCurrentOf(context) == true) Navigator.pop(context);
        });
      }
      return const SizedBox.shrink();
    }
    final creators = _authors.values
        .where((e) => e.title.toLowerCase().contains(_query) || e.id.contains(_query))
        .toList();
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: FractionallySizedBox(
          heightFactor: .82,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: l.creatorFilter,
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    border: const OutlineInputBorder(
                      borderSide: BorderSide.none,
                      borderRadius: BorderRadius.all(Radius.circular(24)),
                    ),
                  ),
                  onChanged: (value) => setState(() => _query = value.trim().toLowerCase()),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  key: ValueKey(_query),
                  itemCount: creators.length + 1 + (_more || creators.isEmpty ? 1 : 0),
                  itemBuilder: (context, i) {
                    if (i == 0) {
                      return ListTile(
                        leading: const CircleAvatar(child: Icon(Icons.dynamic_feed_rounded)),
                        title: Text(l.all),
                        selected: widget.selected.isEmpty,
                        onTap: () => Navigator.pop(context, ''),
                      );
                    }
                    if (i > creators.length) {
                      if (!_more) return Center(child: Text(l.noResults(l.following)));
                      if (_token != null) return const Center(child: CircularProgressIndicator());
                      return TextButton(
                        onPressed: _load,
                        child: Text(_failed ? l.creatorRetry : l.moreCreators),
                      );
                    }
                    final author = creators[i - 1];
                    return ListTile(
                      leading: Avatar(author.avatar, size: 40),
                      title: Text(
                        author.title.isEmpty ? l.accountNumber(author.id) : author.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(l.accountNumber(author.id)),
                      selected: widget.selected == author.id,
                      trailing: widget.selected == author.id
                          ? const Icon(Icons.check_rounded)
                          : null,
                      onTap: () => Navigator.pop(context, author.id),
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
