import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

import '../domain/content.dart';
import '../domain/media_expiry.dart';

part 'download_stream.dart';
part 'download_export.dart';

class _Partial {
  _Partial(this.item, this.bytes, this.total, this.validator);
  final Entry item;
  final int bytes, total;
  final String? validator;
}

class _Transfer {
  _Transfer(this.item, this.client);
  final Entry item;
  final Dio client;
  final abort = CancelToken();
  int bytes = 0;
  int? total;
  String? validator;
  double get progress => total == null || total == 0 ? 0 : bytes / total!;
  bool saving = false, keep = false;
  bool get canceled => abort.isCancelled;

  void cancel({bool pause = false}) {
    if (canceled || saving) return;
    keep = pause;
    abort.cancel();
  }
}

class Downloads extends ChangeNotifier {
  Downloads(this._store, this.owner, {this.directory, this.createClient});
  final SharedPreferences _store;
  final String owner;
  final Future<Directory> Function()? directory;
  final Dio Function()? createClient;

  // Don't forward SDK credentials to media hosts. Each transfer can be
  // canceled, including while waiting for headers or consuming its stream.
  static Dio _client() => Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 25),
      receiveTimeout: const Duration(seconds: 45),
    ),
  );
  final _done = <String, Entry>{};
  final _tasks = <String, _Transfer>{};
  final _failed = <String, Entry>{};
  final _errors = <String, String>{};
  final _partials = <String, _Partial>{};
  final _lengths = <String, int>{};
  bool _closed = false;
  Future<void>? _initializing;
  Future<void> _writes = Future.value();

  String get _key => 'downloads.$owner';
  List<Entry> get files => List.unmodifiable(_done.values);
  List<Entry> get items => [
    for (final task in _tasks.values) task.item,
    ..._failed.values.where((entry) => !_tasks.containsKey(entry.id)),
    for (final partial in _partials.values)
      if (!_tasks.containsKey(partial.item.id) &&
          !_failed.containsKey(partial.item.id) &&
          !has(partial.item))
        partial.item,
    ..._done.values.where((item) => !_tasks.containsKey(item.id)),
  ];
  bool has(Entry item) => item.kind == Kind.video && _done.containsKey(item.id);
  double? progress(Entry item) => item.kind == Kind.video ? _tasks[item.id]?.progress : null;
  String? issue(Entry item) => item.kind == Kind.video ? _errors[item.id] : null;
  bool saving(Entry item) => _tasks[item.id]?.saving ?? false;
  bool paused(Entry item) => _partials.containsKey(item.id) && !_tasks.containsKey(item.id);
  int transferred(Entry item) =>
      _tasks[item.id]?.bytes ?? _partials[item.id]?.bytes ?? _lengths[item.id] ?? 0;
  int? total(Entry item) =>
      _tasks[item.id]?.total ?? _partials[item.id]?.total ?? _lengths[item.id];
  static bool validId(String id) => RegExp(r'^[0-9]+$').hasMatch(id);
  Future<File> _file(String id) async {
    if (!validId(id) || !(validId(owner) || owner == 'guest')) throw const FormatException();
    final base = await (directory ?? getApplicationSupportDirectory)();
    final folder = Directory('${base.path}/offline/$owner');
    await folder.create(recursive: true);
    return File('${folder.path}/$id.mp4');
  }

  Future<void> init() => _initializing ??= _restore();

  Future<void> _restore() async {
    if (kIsWeb) return;
    for (final raw in _store.getStringList(_key) ?? const <String>[]) {
      if (_closed) return;
      try {
        final Object? record = jsonDecode(raw);
        final item = Entry.fromSummary(record);
        if (item == null || item.kind != Kind.video || !validId(item.id)) continue;
        final file = await _file(item.id);
        if (!await file.exists()) continue;
        final size = await file.length();
        if (size <= 0 ||
            record is Map<String, Object?> && record['bytes'] != null && record['bytes'] != size) {
          continue;
        }
        _done[item.id] = item;
        _lengths[item.id] = size;
      } on FormatException {
        debugPrint('跳过损坏的下载记录');
      } on FileSystemException {
        debugPrint('无法访问离线目录');
      }
    }
    if (_closed || !(validId(owner) || owner == 'guest')) return;
    try {
      final base = await (directory ?? getApplicationSupportDirectory)();
      final folder = Directory('${base.path}/offline/$owner');
      if (await folder.exists()) {
        await for (final entity in folder.list(followLinks: false)) {
          if (_closed) return;
          if (entity is! File || !entity.path.endsWith('.mp4.part.json')) continue;
          try {
            final data = jsonDecode(await entity.readAsString());
            final entry = Entry.fromSummary(data);
            if (entry == null ||
                entry.kind != Kind.video ||
                !validId(entry.id) ||
                entity.uri.pathSegments.last != '${entry.id}.mp4.part.json' ||
                has(entry)) {
              continue;
            }
            if (data case {'total': int total, 'validator': final String? validator}) {
              final part = File('${folder.path}/${entry.id}.mp4.part');
              if (!await part.exists()) continue;
              final bytes = await part.length();
              if (bytes > 0 && bytes < total) {
                _partials[entry.id] = _Partial(entry, bytes, total, validator);
              }
            }
          } on FormatException {
            debugPrint('跳过无效续传记录');
          } on FileSystemException {
            debugPrint('无法访问缓存片段');
          }
        }
      }
    } on Exception {
      debugPrint('无法恢复未完成的缓存');
    }
    if (!_closed) notifyListeners();
  }

  Future<void> _serialize(Future<void> Function() commit) {
    final next = _writes.then((_) => commit());
    _writes = next.catchError((Object _) {});
    return next;
  }

  Future<void> _persist() async {
    final saved = await _store.setStringList(
      _key,
      _done.values.map((e) => jsonEncode({...e.summary, 'bytes': _lengths[e.id]})).toList(),
    );
    if (!saved) throw const FileSystemException('离线索引保存失败');
  }

  Future<Uri> fileUri(Entry item) async => (await _file(item.id)).uri;

  Future<VideoPlayerController> controller(Entry item, {VideoPlayerOptions? options}) async =>
      VideoPlayerController.file(await _file(item.id), videoPlayerOptions: options);

  void cancel(Entry item) => _tasks[item.id]?.cancel();

  void pause(Entry item) => _tasks[item.id]?.cancel(pause: true);

  Future<void> dismiss(Entry item) => _serialize(() async {
    if (_tasks.containsKey(item.id)) return;
    try {
      if (_partials.containsKey(item.id)) {
        await _removePartial(File('${(await _file(item.id)).path}.part'));
      }
      _partials.remove(item.id);
      _failed.remove(item.id);
      _errors.remove(item.id);
    } on FileSystemException {
      _errors[item.id] = '无法清理临时文件，请检查存储权限';
    }
    if (!_closed) notifyListeners();
  });

  Future<void> download(Entry item, Uri? uri, {Future<Uri?> Function()? resolve}) async {
    final id = item.id;
    if (has(item) || _closed || _tasks.containsKey(id) || item.kind != Kind.video) return;
    final task = _tasks[id] = _Transfer(item, (createClient ?? _client)());
    _errors.remove(id);
    _failed.remove(id);
    notifyListeners();
    File? temp;
    String? failure;
    try {
      await init();
      if (task.canceled || has(item)) return;
      final dest = await _file(id);
      if (task.canceled) return;
      temp = File('${dest.path}.part');
      await _writes;
      final partial = _partials.remove(id);
      if (partial != null && await temp.exists() && await temp.length() == partial.bytes) {
        task.bytes = partial.bytes;
        task.total = partial.total;
        task.validator = partial.validator;
        if (!_closed) notifyListeners();
      }
      if (task.canceled) return;
      final stream = _DownloadStream(task, temp, () {
        if (!_closed) notifyListeners();
      });
      await stream.fetch(uri, resolve);
      if (task.canceled || _closed) return;
      final received = task.bytes;
      if (received == 0 || received != task.total || await temp.length() != received) {
        throw const _DownloadIssue('视频未完整下载，请重试');
      }
      if (task.canceled || _closed) return;
      task.saving = true;
      notifyListeners();
      await _serialize(() async {
        await temp!.rename(dest.path);
        try {
          await _removePartial(temp!);
        } on FileSystemException {
          debugPrint('清理已完成的续传记录失败');
        }
        temp = null;
        _done[id] = item;
        _lengths[id] = received;
        try {
          await _persist();
        } on Exception {
          _done.remove(id);
          _lengths.remove(id);
          await dest.delete();
          throw const _DownloadIssue('离线记录保存失败，请检查设备存储后重试');
        }
      });
    } on _DownloadIssue catch (e) {
      failure = e.text;
    } on FileSystemException {
      failure = '无法写入缓存，请检查剩余空间和存储权限';
    } on DioException catch (e) {
      failure = switch (e.type) {
        DioExceptionType.connectionTimeout || DioExceptionType.receiveTimeout => '缓存超时，请检查网络后重试',
        _ => '缓存中断，请检查网络后重试',
      };
    } on TimeoutException {
      failure = '缓存超时，请检查网络后重试';
    } on FormatException {
      failure = '无效的视频或账号信息';
    } on Exception {
      failure = '缓存中断，请检查网络后重试';
    } finally {
      task.client.close(force: true);
      final partial = temp;
      if (partial != null) {
        try {
          final size = await partial.exists() ? await partial.length() : 0;
          final total = task.total;
          if ((!task.canceled || task.keep) &&
              total != null &&
              size > 0 &&
              size < total &&
              size == task.bytes &&
              await File('${partial.path}.json').exists()) {
            _partials[id] = _Partial(item, size, total, task.validator);
          } else {
            await _removePartial(partial);
          }
        } on FileSystemException {
          failure = '无法清理临时文件，请检查存储权限';
        }
      }
      _tasks.remove(id);
      if (!task.canceled && !_closed && failure != null) {
        _failed[id] = item;
        _errors[id] = failure;
      }
      if (!_closed) notifyListeners();
    }
  }

  Future<void> remove(Entry item) => _serialize(() async {
    if (!has(item)) return;
    final dest = await _file(item.id);
    if (await dest.exists()) await dest.delete();
    _done.remove(item.id);
    _lengths.remove(item.id);
    if (!_closed) notifyListeners();
    await _persist();
  });

  @override
  void dispose() {
    _closed = true;
    for (final task in _tasks.values) {
      task.cancel(pause: true);
    }
    super.dispose();
  }
}
