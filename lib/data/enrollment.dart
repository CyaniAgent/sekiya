part of 'accounts.dart';

enum Enrollment { register, reset }

enum ServiceDocument { privacy, terms, content }

enum EnrollmentError { email, taken, unknown, code, password, mismatch, rate, offline, other }

/// The main-site forms never sign in, change an active session or contact live.
extension EnrollmentRequests on Accounts {
  Future<void> _request(Future<void> Function() send) async {
    try {
      await send();
    } on OttohubApiException catch (e) {
      if (e.statusCode == 429) throw EnrollmentError.rate;
      throw switch (e.apiCode ?? e.message) {
        'error_email' || 'error_qq_email' => EnrollmentError.email,
        'email_exist' => EnrollmentError.taken,
        'email_unexist' => EnrollmentError.unknown,
        'error_verification_code' ||
        'error_register_verification_code' ||
        'error_passwordreset_verification_code' => EnrollmentError.code,
        'error_pw' => EnrollmentError.password,
        'mismatch_pw' => EnrollmentError.mismatch,
        'too_fast' || 'rate_limited' => EnrollmentError.rate,
        _ => EnrollmentError.other,
      };
    } on OttohubTransportException {
      throw EnrollmentError.offline;
    } on OttohubTimeoutException {
      throw EnrollmentError.offline;
    }
  }

  Future<void> requestCode(Enrollment mode, String email) => _request(() async {
    if (mode == Enrollment.register) {
      await _api.auth.requestRegistrationCode(email.trim());
    } else {
      await _api.auth.requestPasswordResetCode(email.trim());
    }
  });

  Future<void> submitEnrollment(
    Enrollment mode, {
    required String email,
    required String code,
    required String password,
  }) => _request(() async {
    final body = {
      'email': email.trim(),
      if (mode == Enrollment.register)
        'register_verification_code': code.trim()
      else
        'passwordreset_verification_code': code.trim(),
      'pw': password,
      'confirm_pw': password,
    };
    if (mode == Enrollment.register) {
      await _api.auth.register(body);
    } else {
      await _api.auth.resetPassword(body);
    }
  });

  Future<String> document(ServiceDocument type) async {
    final documents = (await _api.system.legalDocuments()).data.object('documents');
    final key = switch (type) {
      ServiceDocument.privacy => 'privacy_policy_url',
      ServiceDocument.terms => 'terms_of_service_url',
      ServiceDocument.content => 'platform_content_review_specification_url',
    };
    final value = documents?[key];
    final uri = value is String ? Uri.tryParse(value) : null;
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.userInfo.isNotEmpty ||
        uri.port != 443 ||
        !(uri.host == 'ottohub.cn' || uri.host.endsWith('.ottohub.cn'))) {
      throw const FormatException();
    }
    final client = http.Client();
    try {
      const timeout = Duration(seconds: 12);
      final response = await client
          .send(http.Request('GET', uri)..followRedirects = false)
          .timeout(timeout);
      if (response.statusCode != 200) throw const FormatException();
      const maxBytes = 2 * 1024 * 1024;
      int length = 0;
      final text = await response.stream
          .map((chunk) {
            length += chunk.length;
            if (length > maxBytes) throw const FormatException();
            return chunk;
          })
          .transform(utf8.decoder)
          .join()
          .timeout(timeout);
      if (text.trim().isEmpty) throw const FormatException();
      return text;
    } finally {
      client.close();
    }
  }
}
