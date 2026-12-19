import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

/// A short-lived seekable source for mpv. Only the current playback session
/// knows the loopback path. No account headers or signed links go to disk.
class VideoBuffer {
  VideoBuffer(this.source);
  final Uri source;
  final _client = HttpClient()
    ..autoUncompress = false
    ..connectionTimeout = const Duration(seconds: 8)
    ..maxConnectionsPerHost = 6;
  static const _size = 256 * 1024;
  static const _capacity = 8 * 1024 * 1024 ~/ _size;
  static const _ahead = 5;
  final _blocks = <int, _Block>{};
  HttpServer? _server;
  String? _validator;
  int _length = 0;
  int _reader = 0;
  int _delivered = 0;

  // A seek may take many seconds before mpv updates its media timestamps.
  // Count bytes consumed by the latest request, excluding speculative reads.
  int get deliveredBytes => _delivered;
  bool _closed = false;
  final _ready = Completer<bool>();
  static final _random = Random.secure();
  final _path = '/${base64Url.encode(List.generate(24, (_) => _random.nextInt(256)))}/video.mp4';

  Future<Uri> open() async {
    try {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      if (_closed) {
        await server.close(force: true);
        return source;
      }
      _server = server;
      server.listen(_serve, onError: (Object _) => close());
      _load(0);
      final supported = await _ready.future.timeout(
        const Duration(seconds: 8),
        onTimeout: () => false,
      );
      if (supported && !_closed) {
        return Uri(scheme: 'http', host: server.address.address, port: server.port, path: _path);
      }
    } on Exception {
      // Direct playback remains available without local sockets or HTTP ranges.
    }
    close();
    return source;
  }

  void close() {
    if (_closed) return;
    _closed = true;
    if (!_ready.isCompleted) _ready.complete(false);
    _client.close(force: true);
    unawaited(_server?.close(force: true));
    for (final block in _blocks.values) {
      block.signal(failed: true);
    }
    _blocks.clear();
  }

  _Block _load(int index) {
    final previous = _blocks.remove(index);
    if (previous != null && !previous.failed) {
      _blocks[index] = previous;
      return previous;
    }
    final block = _Block(Uint8List(_size));
    _blocks[index] = block;
    while (_blocks.length > _capacity) {
      final oldest = _blocks.keys.first;
      _blocks.remove(oldest)!.signal(failed: true);
    }
    unawaited(_fill(index, block));
    return block;
  }

  Future<void> _fill(int index, _Block block) async {
    final base = index * _size;
    var attempts = 0;
    while (!_closed && !block.failed) {
      final offset = base + block.filled;
      final last = _length == 0 ? base + _size - 1 : min(base + _size, _length) - 1;
      if (offset > last) return;
      try {
        final req = await _client.getUrl(source).timeout(const Duration(seconds: 10));
        if (_closed || block.failed) {
          req.abort();
          return;
        }
        req.headers.set(HttpHeaders.rangeHeader, 'bytes=$offset-$last');
        req.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
        if (_validator != null) req.headers.set(HttpHeaders.ifRangeHeader, _validator!);
        final res = await req.close().timeout(const Duration(seconds: 12));
        final range = RegExp(
          r'^bytes (\d+)-(\d+)/(\d+)$',
          caseSensitive: false,
        ).firstMatch(res.headers.value(HttpHeaders.contentRangeHeader) ?? '');
        final start = int.tryParse(range?.group(1) ?? '');
        final end = int.tryParse(range?.group(2) ?? '');
        final total = int.tryParse(range?.group(3) ?? '');
        final etag = res.headers.value(HttpHeaders.etagHeader);
        final validator = etag != null && !etag.startsWith('W/')
            ? etag
            : res.headers.value(HttpHeaders.lastModifiedHeader);
        final mime = res.headers.contentType?.mimeType;
        if (res.statusCode != 206 ||
            start != offset ||
            total == null ||
            total <= 0 ||
            end == null ||
            end < offset ||
            end != min(total - 1, last) ||
            res.contentLength != -1 && res.contentLength != end - offset + 1 ||
            _length != 0 && total != _length ||
            _validator != null && validator != null && _validator != validator ||
            mime != null &&
                !mime.startsWith('video/') &&
                !const {
                  'binary/octet-stream',
                  'application/octet-stream',
                  'application/mp4',
                }.contains(mime)) {
          await res.listen(null, onError: (Object _) {}).cancel();
          if (res.statusCode >= 500 || res.statusCode == 408 || res.statusCode == 429) {
            throw const HttpException('暂时无法读取片段');
          }
          break;
        }
        if (_closed || block.failed) return;
        if (_length == 0) {
          _length = total;
          _validator = validator;
          if (!_ready.isCompleted) _ready.complete(true);
        }
        await for (final bytes in res.timeout(const Duration(seconds: 10))) {
          if (_closed || block.failed) return;
          if (base + block.filled + bytes.length > end + 1) {
            block.signal(failed: true);
            return;
          }
          block.bytes.setRange(block.filled, block.filled + bytes.length, bytes);
          block.filled += bytes.length;
          block.signal();
        }
        if (block.filled == end - base + 1) return;
      } on Exception {
        if (_closed || block.failed) return;
      }
      if (++attempts > 2) break;
      await Future<void>.delayed(Duration(milliseconds: 250 * attempts));
    }
    if (!_ready.isCompleted) _ready.complete(false);
    block.signal(failed: true);
  }

  static final _range = RegExp(r'^bytes=(\d+)-(\d*)$');
  Future<void> _serve(HttpRequest request) async {
    final response = request.response;
    try {
      if (request.uri.path != _path ||
          _closed ||
          _length == 0 ||
          request.method != 'GET' && request.method != 'HEAD') {
        response.statusCode = HttpStatus.notFound;
        return;
      }
      final range = request.headers.value(HttpHeaders.rangeHeader);
      final match = range == null ? null : _range.firstMatch(range);
      var offset = range == null ? 0 : int.tryParse(match?.group(1) ?? '') ?? -1;
      final last = min(int.tryParse(match?.group(2) ?? '') ?? _length - 1, _length - 1);
      if (offset < 0 || offset > last) {
        response.statusCode = HttpStatus.requestedRangeNotSatisfiable;
        response.headers.set(HttpHeaders.contentRangeHeader, 'bytes */$_length');
        return;
      }
      response.headers.set(HttpHeaders.acceptRangesHeader, 'bytes');
      response.headers.contentType = ContentType('video', 'mp4');
      response.contentLength = last - offset + 1;
      if (range != null) {
        response.statusCode = HttpStatus.partialContent;
        response.headers.set(HttpHeaders.contentRangeHeader, 'bytes $offset-$last/$_length');
      }
      if (request.method == 'HEAD') return;
      final reader = ++_reader;
      var disconnected = false;
      unawaited(
        response.done.then<void>(
          (_) {
            disconnected = true;
          },
          onError: (Object _) {
            disconnected = true;
          },
        ),
      );
      while (!_closed && !disconnected && offset <= last) {
        final index = offset ~/ _size;
        final block = _load(index);
        // After a seek the old request can linger until its socket drains.
        // Only prefetch ahead of the new read position.
        if (reader == _reader) {
          for (var i = index + 1; i <= index + _ahead && i * _size <= last; i++) {
            if (!_blocks.containsKey(i)) _load(i);
          }
        }
        final start = index * _size;
        while (!_closed && !disconnected && offset <= last && offset < start + _size) {
          if (block.failed) return;
          if (offset >= start + block.filled) {
            await block.changed;
            continue;
          }
          final until = min(last + 1, start + block.filled);
          response.add(Uint8List.sublistView(block.bytes, offset - start, until - start));
          await response.flush();
          if (reader == _reader) _delivered += until - offset;
          offset = until;
        }
      }
    } on Exception {
      // mpv may close a previous range at any time when seeking.
    } finally {
      try {
        await response.close();
      } on Exception {
        // The reader moved elsewhere or playback was stopped.
      }
    }
  }
}

class _Block {
  _Block(this.bytes);
  final Uint8List bytes;
  int filled = 0;
  bool failed = false;
  Completer<void>? _waiter;
  Future<void> get changed => (_waiter ??= Completer<void>()).future;
  void signal({bool failed = false}) {
    this.failed = this.failed || failed;
    _waiter?.complete();
    _waiter = null;
  }
}
