part of 'comments.dart';

/// A local layer in the details column, never a barrier over the player.
class VideoReplyPane extends StatefulWidget {
  const VideoReplyPane({
    required this.subject,
    required this.active,
    required this.child,
    super.key,
  });

  final Entry subject;
  final bool active;
  final Widget child;

  @override
  State<VideoReplyPane> createState() => _VideoReplyPaneState();
}

class _VideoReplyPaneState extends State<VideoReplyPane> {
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
  }

  void _close() {
    if (_parent == null) return;
    setState(() {
      _parent = null;
      _recordReply = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final parent = _parent;
    return PopScope(
      canPop: !widget.active || parent == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && widget.active) _close();
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          Visibility(visible: parent == null, maintainState: true, child: widget.child),
          if (parent != null)
            Material(
              key: const ValueKey('video-reply-pane'),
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
