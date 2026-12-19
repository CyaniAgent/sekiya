part of 'offline.dart';

class _DownloadIssue implements Exception {
  const _DownloadIssue(this.text, {this.retry = false});
  final String text;
  final bool retry;
}

Future<void> _removePartial(File file) async {
  for (final target in [file, File('${file.path}.json')]) {
    if (await target.exists()) await target.delete();
  }
}

class _Segment {
  const _Segment(this.start, this.limit, this.total, this.validator);
  final int start;
  final int? limit, total;
  final String? validator;

  // Some nodes send an unsolicited 206 even for a full GET.
  static _Segment parse(Response<ResponseBody> response) {
    final status = response.statusCode;
    if (status != 200 && status != 206) {
      throw _DownloadIssue(
        '视频请求失败（$status），请重试',
        retry: status == 408 || status == 429 || status != null && status >= 500,
      );
    }
    final headers = response.headers;
    final type = headers.value('content-type')?.split(';').first.trim().toLowerCase() ?? '';
    if (type.isNotEmpty &&
        !type.startsWith('video/') &&
        !const {
          'application/octet-stream',
          'binary/octet-stream',
          'application/mp4',
          'application/x-download',
        }.contains(type)) {
      throw const _DownloadIssue('该线路未返回可缓存的视频文件');
    }
    final etag = headers.value('etag');
    final modified = headers.value('last-modified');
    final validator = etag != null && RegExp(r'^"[^"\r\n]{1,256}"$').hasMatch(etag)
        ? etag
        : modified != null &&
              RegExp(r'^[A-Za-z]{3}, \d\d [A-Za-z]{3} \d{4} \d\d:\d\d:\d\d GMT$').hasMatch(modified)
        ? modified
        : null;
    final lengthText = headers.value('content-length');
    final length = int.tryParse(lengthText ?? '');
    final encoding = headers.value('content-encoding');
    if (lengthText != null && (length == null || length <= 0) ||
        encoding != null && encoding.toLowerCase() != 'identity') {
      throw const _DownloadIssue('无法校验视频长度，请切换线路');
    }
    final range = headers.value('content-range');
    if (status == 200 && range == null) return _Segment(0, length, length, validator);
    final parts = RegExp(
      r'^bytes\s+(\d+)-(\d+)/(\d+)$',
      caseSensitive: false,
    ).firstMatch(range?.trim() ?? '');
    final start = int.tryParse(parts?.group(1) ?? '');
    final end = int.tryParse(parts?.group(2) ?? '');
    final total = int.tryParse(parts?.group(3) ?? '');
    if (start == null ||
        end == null ||
        total == null ||
        start < 0 ||
        start > end ||
        end >= total ||
        length != null && length != end - start + 1 ||
        status == 200 && (start != 0 || end != total - 1)) {
      throw const _DownloadIssue('视频分段信息错误，请重试或切换线路');
    }
    return _Segment(start, end + 1, total, validator);
  }
}

class _DownloadStream {
  _DownloadStream(this.task, this.file, this.update);
  final _Transfer task;
  final File file;
  final VoidCallback update;
  final _watch = Stopwatch()..start();

  Future<void> fetch(Uri? initial, Future<Uri?> Function()? resolve) async {
    var source = resolve != null && needsRenewal(initial) ? null : initial;
    var retries = 0, renewals = 0, resets = 0;
    var verify = task.bytes > 0;
    while (!task.canceled) {
      try {
        source ??= await resolve?.call();
        if (task.canceled) return;
        if (source == null ||
            webUri(source.toString()) == null ||
            source.path.toLowerCase().endsWith('.m3u8')) {
          throw const _DownloadIssue('此视频暂无可缓存的直连线路');
        }
        // Without an If-Range validator, verify the old tail before joining data
        // from a newly resolved URL or another session.
        final check = verify && task.validator == null ? task.bytes.clamp(0, 4096) : 0;
        final from = task.bytes - check;
        final res = await task.client.getUri<ResponseBody>(
          source,
          cancelToken: task.abort,
          options: Options(
            responseType: ResponseType.stream,
            validateStatus: (_) => true,
            headers: <String, String>{
              'Accept-Encoding': 'identity',
              if (task.bytes > 0) 'Range': 'bytes=$from-',
              if (task.bytes > 0 && task.validator != null) 'If-Range': task.validator!,
            },
          ),
        );
        final body = res.data;
        if (body == null) throw const _DownloadIssue('没有收到视频数据，请重试');
        var consumed = false;
        try {
          if (task.canceled) return;
          if (const {401, 403, 410}.contains(res.statusCode)) {
            if (renewals++ >= 1 || resolve == null) throw const _DownloadIssue('视频地址已失效，请重试');
            source = null;
            verify = true;
            continue;
          }
          if (res.statusCode == 416 && task.bytes > 0 && resets++ == 0) {
            await _reset();
            continue;
          }
          final segment = _Segment.parse(res);
          if (res.statusCode == 206 && segment.start != from) {
            throw const _DownloadIssue('视频分段偏移错误，请切换线路');
          }
          if (res.statusCode == 200 || task.bytes == 0) {
            // A server ignoring Range returns the complete file. Never append it.
            await _reset();
          } else if (task.total != segment.total ||
              task.validator != null &&
                  segment.validator != null &&
                  task.validator != segment.validator ||
              segment.limit! <= task.bytes) {
            if (resets++ > 0) throw const _DownloadIssue('视频已变更，请重新缓存');
            await _reset();
            continue;
          }
          task.total = segment.total;
          task.validator = segment.validator ?? task.validator;
          if (task.total != null) {
            await File('${file.path}.json').writeAsString(
              jsonEncode({...task.item.summary, 'total': task.total, 'validator': task.validator}),
              flush: true,
            );
          }
          if (task.canceled) return;
          consumed = true;
          try {
            await _write(body.stream, segment);
          } on _ContentChanged {
            if (resets++ > 0) throw const _DownloadIssue('视频已变更，请重新缓存');
            await _reset();
            continue;
          }
          if (task.canceled) return;
          if (task.bytes == 0 || segment.limit != null && task.bytes != segment.limit) {
            throw const _DownloadIssue('视频未完整下载，请重试', retry: true);
          }
          task.total ??= task.bytes;
          if (task.bytes == task.total) return;
          retries = 0;
          verify = false;
        } finally {
          if (!consumed) await body.stream.listen(null, onError: (Object _) {}).cancel();
        }
      } on Exception catch (e) {
        if (task.canceled) return;
        if (e is _DownloadIssue && !e.retry ||
            e is FileSystemException ||
            e is FormatException ||
            retries >= 2) {
          rethrow;
        }
        verify = true;
        if (task.total == null) await _reset();
        await Future.any<void>([
          Future<void>.delayed(Duration(milliseconds: 450 << retries++)),
          task.abort.whenCancel.then<void>((_) {}),
        ]);
      }
    }
  }

  Future<void> _reset() async {
    task.bytes = 0;
    task.total = null;
    task.validator = null;
    await _removePartial(file);
  }

  Future<void> _write(Stream<Uint8List> source, _Segment segment) async {
    final overlap = task.bytes - segment.start;
    final tail = overlap == 0
        ? const <int>[]
        : await file.openRead(segment.start, task.bytes).expand((chunk) => chunk).toList();
    if (tail.length != overlap) throw const _ContentChanged();
    final sink = await file.open(mode: FileMode.append);
    var index = 0;
    var sniffing = task.bytes == 0;
    try {
      await for (final chunk in source.timeout(const Duration(seconds: 45))) {
        if (task.canceled) break;
        var skip = 0;
        while (index < tail.length && skip < chunk.length) {
          if (chunk[skip++] != tail[index++]) throw const _ContentChanged();
        }
        if (skip == chunk.length) continue;
        if (sniffing) {
          for (final b in chunk) {
            if (const [9, 10, 13, 32, 239, 187, 191].contains(b)) continue;
            if (const [35, 60, 123, 91].contains(b)) {
              throw const _DownloadIssue('该线路未返回可缓存的视频文件');
            }
            sniffing = false;
            break;
          }
          if (sniffing) throw const _DownloadIssue('文件头无效');
        }
        final next = task.bytes + chunk.length - skip;
        if (segment.limit != null && next > segment.limit!) {
          throw const _DownloadIssue('视频大小与服务器不一致');
        }
        final first = task.bytes == 0;
        await sink.writeFrom(chunk, skip);
        task.bytes = next;
        if (first || next == task.total || _watch.elapsedMilliseconds >= 350) {
          _watch.reset();
          update();
        }
      }
    } finally {
      await sink.close();
    }
  }
}

class _ContentChanged implements Exception {
  const _ContentChanged();
}
