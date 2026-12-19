/// Only trust explicit expiry fields. Unknown links are still retried on errors.
DateTime? mediaExpiry(Uri uri) {
  final fields = {
    for (final pair in uri.queryParameters.entries) pair.key.toLowerCase(): pair.value,
  };
  for (final key in ['expires', 'expire', 'deadline', 'exp']) {
    final raw = fields[key];
    if (raw == null) continue;
    final unix = int.tryParse(raw);
    if (unix != null) {
      if (unix >= 1000000000 && unix <= 9999999999999) {
        return DateTime.fromMillisecondsSinceEpoch(
          unix < 100000000000 ? unix * 1000 : unix,
          isUtc: true,
        );
      }
    } else if (DateTime.tryParse(raw) case final date?) {
      return date.toUtc();
    }
  }
  for (final prefix in ['x-amz', 'x-goog']) {
    final at = DateTime.tryParse(fields['$prefix-date'] ?? '');
    final ttl = int.tryParse(fields['$prefix-expires'] ?? '');
    if (at != null && ttl != null && ttl >= 0 && ttl <= 604800) {
      return at.toUtc().add(Duration(seconds: ttl));
    }
  }
  return null;
}

bool needsRenewal(Uri? uri, {DateTime? now}) {
  if (uri == null || !uri.hasQuery) return false;
  final expiry = mediaExpiry(uri);
  return expiry != null &&
      !expiry.isAfter((now ?? DateTime.now()).add(const Duration(seconds: 30)));
}
