import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/accounts.dart';
import '../domain/content_link.dart';
import 'browse.dart';

/// One subscription for cold launches and subsequent intents. Wait until the
/// navigator can push and any account restoration has completed.
class IncomingLinks extends NavigatorObserver {
  IncomingLinks(Stream<Uri>? links, {this._paused = false}) {
    _sub = links?.listen(
      _receive,
      onError: (Object error) {
        debugPrint('Could not read incoming link: ${error.runtimeType}');
      },
    );
  }

  StreamSubscription<Uri>? _sub;
  ContentLink? _pending;
  Route<dynamic>? _top;
  Accounts? _waiting;
  bool _scheduled = false;
  bool _paused;

  void resume() {
    _paused = false;
    _schedule();
  }

  @override
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) {
    _top = topRoute;
    _schedule();
  }

  void _receive(Uri uri) {
    if (!uri.hasScheme) return;
    final link = ContentLink.parse(uri.toString());
    if (link == null) return;
    _pending = link;
    _schedule();
  }

  void _schedule() {
    if (_paused || _pending == null || _scheduled || _top is! PageRoute) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      final link = _pending;
      final route = _top;
      if (link == null || route is! PageRoute || !route.isCurrent) return;
      final context = route.subtreeContext;
      if (context == null || !context.mounted) return;
      final auth = context.read<Accounts>();
      if (auth.busy(Site.main)) {
        if (_waiting == null) {
          _waiting = auth;
          auth.addListener(_schedule);
        }
        return;
      }
      _waiting?.removeListener(_schedule);
      _waiting = null;
      _pending = null;
      unawaited(openContentLink(context, link));
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void dispose() {
    _waiting?.removeListener(_schedule);
    _pending = null;
    unawaited(_sub?.cancel());
  }
}
