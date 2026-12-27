/// Persist public reusable links only. A signed URL still works in the viewer,
/// but its credential must not be stored or copied into a new message.
String? reusableImageUrl(String raw) {
  final uri = webUri(raw);
  if (uri == null || uri.queryParameters.keys.any(_isValidationParameter)) return null;
  return uri.removeFragment().toString();
}

const _validationParameters = {
  'access_token',
  'auth',
  'auth_key',
  'auth_token',
  'authorization',
  'deadline',
  'exp',
  'expire',
  'expires',
  'expiration',
  'expiry',
  'hdnea',
  'hdnts',
  'key_pair_id',
  'nonce',
  'ossaccesskeyid',
  'policy',
  'sig',
  'sign',
  'signature',
  'timestamp',
  'cache_bust',
  'cachebuster',
  'cache_busting',
  'cachebreak',
  'cache_break',
  'cache_refresh',
  'refresh',
  'cb',
  'token',
  'ts',
  'txsecret',
  'txtime',
  'validation',
  'validation_token',
  'verification',
  'verify',
  'wos_secret_token',
  'wos_signature',
  '__gda__',
};

/// Retains image variants in the key while removing expiring authorization data.
String imageCacheKey(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null) return url;

  final retained =
      uri.queryParametersAll.entries.where((entry) => !_isValidationParameter(entry.key)).toList()
        ..sort((a, b) => a.key.toLowerCase().compareTo(b.key.toLowerCase()));
  if (retained.isEmpty) return uri.removeFragment().toString().split('?').first;
  return uri
      .replace(queryParameters: Map<String, List<String>>.fromEntries(retained))
      .removeFragment()
      .toString();
}

Uri? webUri(String? raw) {
  if (raw == null) return null;
  final uri = Uri.tryParse(raw.trim());
  if (uri == null || !uri.isScheme('https') || uri.host.isEmpty || uri.userInfo.isNotEmpty) {
    return null;
  }
  return uri;
}

bool _isValidationParameter(String name) {
  final key = name.toLowerCase().replaceAll('-', '_');
  return _validationParameters.contains(key) ||
      key.startsWith('x_amz_') ||
      key.startsWith('x_goog_') ||
      const {
        'x_oss_signature',
        'x_oss_credential',
        'x_oss_date',
        'x_oss_expires',
        'x_oss_security_token',
      }.contains(key);
}
