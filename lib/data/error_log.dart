import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum PlayerFailure { initialization, interrupted, stalled }

class ErrorLog extends ChangeNotifier {
  static final instance = ErrorLog();
  static const _entriesKey = 'diagnostics.entries.v1';
  static const _enabledKey = 'diagnostics.enabled';
  static const _limit = 100;
  static const _routes = {
    'danmaku',
    'video',
    'live',
    'comment',
    'user',
    'auth',
    'profile',
    'im',
    'blog',
    'seiga',
    'media',
    'channel',
    'moderation',
    'posts',
    'collection',
  };
  static const _codes = {
    'system_error',
    'error_color',
    'error_mode',
    'error_font_size',
    'error_render',
    'error_time',
    'error_token',
    'too_many_request',
    'not_reviewer',
  };

  SharedPreferences? _store;
  bool _enabled = true;
  bool get enabled => _enabled;
  final _entries = <String>[];
  List<String> get entries => List.unmodifiable(_entries);
  bool _scheduled = false;

  void initialize(SharedPreferences store) {
    _store = store;
    _enabled = store.get(_enabledKey) != false;
    final saved = store.get(_entriesKey);
    _entries.clear();
    if (saved is List) _entries.addAll(saved.whereType<String>().take(_limit));
  }

  void setEnabled(bool value) {
    _enabled = value;
    notifyListeners();
    unawaited(_save());
  }

  void clear() {
    _entries.clear();
    notifyListeners();
    unawaited(_save());
  }

  Future<void> _save() async {
    final store = _store;
    if (store == null) return;
    try {
      await store.setStringList(_entriesKey, List.of(_entries));
      if (store.get(_enabledKey) != enabled) await store.setBool(_enabledKey, enabled);
    } catch (_) {
      // Diagnostics must never replace an application failure.
    }
  }

  void recordRequest(OttohubErrorEvent event) {
    if (!_enabled || event.errorType == 'OttohubCancelledException') return;
    // Never persist a URI, exception message, body, stack trace or user-supplied value.
    final segments = event.uri.pathSegments;
    final route = segments.length >= 2 && segments.first == 'api' && _routes.contains(segments[1])
        ? '/api/${segments[1]}'
        : 'API';
    final method = const {'GET', 'POST', 'PUT', 'PATCH', 'DELETE'}.contains(event.method)
        ? event.method
        : 'HTTP';
    final type = switch (event.errorType) {
      'OttohubTimeoutException' => 'timeout',
      'OttohubTransportException' => 'transport',
      'OttohubFormatException' => 'format',
      _ => 'request',
    };
    _append(
      [
        '$method $route',
        if (event.statusCode != null) 'HTTP ${event.statusCode}' else type,
        if (_codes.contains(event.apiCode)) event.apiCode!,
        if (event.willRetry || event.attempt > 1) 'attempt ${event.attempt}',
      ].join(' · '),
    );
  }

  void recordPlayer(PlayerFailure failure) => _append('Player · ${failure.name}');

  void recordRuntime(Object error, {required bool framework}) {
    final kind = switch (error) {
      FlutterError() => 'FlutterError',
      AssertionError() => 'AssertionError',
      StateError() => 'StateError',
      RangeError() => 'RangeError',
      TypeError() => 'TypeError',
      FormatException() => 'FormatException',
      TimeoutException() => 'TimeoutException',
      _ => 'Unhandled error',
    };
    _append('${framework ? 'Flutter' : 'Dart'} · $kind');
  }

  void _append(String message) {
    if (!_enabled) return;
    final stamp = DateTime.now().toIso8601String().substring(0, 19).replaceFirst('T', ' ');
    _entries.insert(0, '$stamp · $message');
    if (_entries.length > _limit) _entries.removeLast();
    // Defer notifications so a Flutter build failure cannot trigger another build mid-frame.
    if (_scheduled) return;
    _scheduled = true;
    scheduleMicrotask(() {
      _scheduled = false;
      notifyListeners();
      unawaited(_save());
    });
  }
}
