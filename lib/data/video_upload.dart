import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';

import 'submission.dart';

/// One editor operation. Only the SDK gets account credentials; object storage
/// receives a streaming PUT with the signed URL and a known content length.
class VideoUpload {
  VideoUpload(this._api, {Dio? storage})
    : _session = _api.token,
      _storage =
          storage ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 20),
              sendTimeout: const Duration(minutes: 15),
              receiveTimeout: const Duration(seconds: 60),
            ),
          );

  final OttohubClient _api;
  final String? _session;
  final Dio _storage;
  final _abort = CancelToken();
  final _cancel = OttohubCancellationToken();
  static const _minPart = 5 * 1024 * 1024;
  static const _targetPart = 8 * 1024 * 1024;
  static const _invalid = SubmissionIssue('上传地址无效，请重试');

  bool get cancelled => _abort.isCancelled;
  void cancel() {
    _cancel.cancel();
    if (!cancelled) _abort.cancel();
  }

  void close() {
    cancel();
    _storage.close(force: true);
  }

  void check() {
    if (cancelled) throw const SubmissionIssue('已取消上传');
    if (_session == null || _api.token != _session) throw const SubmissionIssue('账号已切换');
  }

  static Uri _endpoint(String? address) {
    final uri = Uri.tryParse(address ?? '');
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty || uri.userInfo.isNotEmpty) {
      throw _invalid;
    }
    return uri;
  }

  static String _path(String? value) {
    if (value == null || value.trim().isEmpty || value.contains('?') || value.contains('#')) {
      throw _invalid;
    }
    return value;
  }

  static void _validateSize(int bytes, int? limit) {
    if (limit != null && limit > 0 && bytes > limit) {
      throw SubmissionIssue('文件超过限制（最大 ${(limit / 1048576).toStringAsFixed(1)} MB）');
    }
  }

  Future<String> send(SelectedMedia media, void Function(double) progress) async {
    check();
    if (await media.file.length() != media.size) throw const SubmissionIssue('文件已变更，请重新选择');
    check();
    return _api.withCancellationToken(_cancel, () async {
      if (!media.isCover && media.size > _minPart) return _multipart(media, progress);
      final info =
          (await (media.isCover
                  ? _api.uploads.requestVideoCoverUpload(extension: media.extension)
                  : _api.uploads.requestVideoUpload(extension: media.extension)))
              .data;
      check();
      final path = _path(info.path);
      final limit = info.maxFileSize;
      _validateSize(
        media.size,
        media.isCover && (limit == null || limit <= 0) ? 3 * 1024 * 1024 : limit,
      );
      await _put(media, _endpoint(info.url), 0, media.size, progress, single: true);
      check();
      return path;
    });
  }

  Future<String> _multipart(SelectedMedia media, void Function(double) progress) async {
    final count = (media.size / _targetPart).ceil().clamp(2, 100);
    final info = (await _api.uploads.requestMultipartVideoUpload(
      extension: media.extension,
      partCount: count,
    )).data;
    check();
    _validateSize(media.size, info.maxFileSize);
    final parts = [...info.parts]..sort((a, b) => (a.partNumber ?? 0).compareTo(b.partNumber ?? 0));
    if (parts.length != count ||
        info.partCount != null && info.partCount != count ||
        (info.fileName ?? '').isEmpty ||
        (info.uploadId ?? '').isEmpty) {
      throw _invalid;
    }
    final minSize = info.minPartSize ?? _minPart;
    final size = math.max(minSize, (media.size / count).ceil());
    if (size * (count - 1) >= media.size || minSize <= 0) throw _invalid;
    final endpoints = <Uri>[];
    for (final (i, part) in parts.indexed) {
      if (part.partNumber != i + 1) throw _invalid;
      endpoints.add(_endpoint(part.url));
    }
    final completed = <Map<String, Object>>[];
    for (final (i, uri) in endpoints.indexed) {
      final end = i == count - 1 ? media.size : (i + 1) * size;
      final etag = await _put(media, uri, i * size, end, progress, single: false);
      if (etag == null || etag.isEmpty) throw const SubmissionIssue('未收到分片回执，请重试');
      completed.add({'part_number': i + 1, 'etag': etag});
    }
    check();
    final result = await _api.uploads.completeVideoMultipart({
      'file_name': info.fileName!,
      'upload_id': info.uploadId!,
      'parts': completed,
    });
    check();
    return _path(result.data.string('path'));
  }

  Future<String?> _put(
    SelectedMedia media,
    Uri uri,
    int start,
    int end,
    void Function(double) progress, {
    required bool single,
  }) async {
    for (var attempt = 0; ; attempt++) {
      check();
      try {
        final result = await _storage.putUri<Object?>(
          uri,
          data: media.file.openRead(start, end),
          options: Options(
            responseType: ResponseType.plain,
            followRedirects: false,
            headers: {
              Headers.contentLengthHeader: end - start,
              if (single) Headers.contentTypeHeader: media.mime,
            },
          ),
          cancelToken: _abort,
          onSendProgress: (bytes, _) {
            if (!cancelled) progress(((start + bytes) / media.size).clamp(0, 1));
          },
        );
        check();
        progress(end / media.size);
        return result.headers.value('etag')?.trim();
      } on DioException catch (e) {
        check();
        final code = e.response?.statusCode;
        if (attempt >= 2 || code != null && code < 500 && code != 408 && code != 429) {
          throw SubmissionIssue(code == null ? '上传中断，请检查网络后重试' : '文件上传失败（$code）');
        }
        await Future.any<void>([
          Future<void>.delayed(Duration(milliseconds: 500 << attempt)),
          _cancel.whenCancelled,
        ]);
      }
    }
  }
}
