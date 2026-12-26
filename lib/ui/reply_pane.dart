part of 'comments.dart';

/// Covers only its column, keeping video controls or post tabs accessible.
class ReplyPane extends StatefulWidget {
  const ReplyPane({
    required this.subject,
    required this.active,
    required this.child,
    this.onThreadChanged,
    super.key,
  });

  final Entry subject;
  final bool active;
  final Widget child;
  final ValueChanged<bool>? onThreadChanged;

  @override
  State<ReplyPane> createState() => _ReplyPaneState();
}

class _ReplyPaneState extends State<ReplyPane> {
  Entry? _parent;
  int _count = 0;
  VoidCallback? _recordReply;

  void open(Entry parent, int count, VoidCallback recordReply) {
    if (_parent != null) return;
    setState(() {
      _parent = parent;
      _count = count;
      _recordReply = recordReply;
    });
    widget.onThreadChanged?.call(true);
  }

  void _close() {
    if (_parent == null) return;
    setState(() {
      _parent = null;
      _recordReply = null;
    });
    widget.onThreadChanged?.call(false);
  }

  @override
  Widget build(BuildContext context) {
    final parent = _parent;
    final active = widget.active && TouchTabPages.activeOf(context);
    return PopScope(
      canPop: !active || parent == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && active) _close();
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          Visibility(visible: parent == null, maintainState: true, child: widget.child),
          if (parent != null)
            Material(
              key: ValueKey('${widget.subject.kind.name}-reply-pane'),
              color: Theme.of(context).colorScheme.surface,
              child: _ThreadEntrance(
                offset: 30,
                child: _Comments(
                  widget.subject,
                  parent: parent,
                  replyCount: _count,
                  showComposer: true,
                  revision: 0,
                  onClose: _close,
                  onReplySent: () {
                    if (!mounted || _parent != parent) return;
                    _recordReply?.call();
                    setState(() => _count++);
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}
