import 'package:dio/dio.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../i18n/strings.g.dart';
import 'captcha.dart';

enum SignupResultType {
  immediate,
  emailVerificationPending,
  approvalPending,
  approvalAndEmailPending,
  cancelled,
}

class const SignupResult({
  required final SignupResultType type,
  final String? token,
});

class SignupFailedException implements Exception {
  const new(this.message);

  final String message;

  @override
  String toString() => message;
}

String? validateSignupUsername(String username) {
  if (username.isEmpty) {
    return null;
  }
  if (!RegExp('^[a-zA-Z0-9_]+\$').hasMatch(username)) {
    return t.misskey.usernameInvalidFormat;
  }
  if (username.length > 20) {
    return t.misskey.tooLong;
  }
  return null;
}

double signupPasswordStrength(String password) {
  var power = 0.018;
  if (RegExp('[a-zA-Z]').hasMatch(password) &&
      RegExp('[0-9]').hasMatch(password)) {
    power += 0.020;
  }
  if (RegExp('[a-z]').hasMatch(password) &&
      RegExp('[A-Z]').hasMatch(password)) {
    power += 0.015;
  }
  if (RegExp(r'''[!\x22\#$%&@'()*+,-./_]''').hasMatch(password)) {
    power += 0.02;
  }
  return (power * password.length).clamp(0.0, 1.0);
}

String _signupServerErrorMessage(Object? data) {
  final message = switch (data) {
    {'message': final String message} => message,
    {'error': {'message': final String message}} => message,
    _ => null,
  };
  return switch (message) {
    'DUPLICATED_USERNAME' ||
    'USED_USERNAME' ||
    'DENIED_USERNAME' => t.aria.signupUsernameUnavailable,
    'EMAIL_NOT_PROVIDED' => t.aria.signupEmailRequired,
    _ => message ?? t.aria.signupFailed,
  };
}

Future<Map<String, dynamic>?> _postEndpoint(
  Dio dio,
  Uri serverUrl,
  String endpoint,
  Map<String, dynamic> data,
) async {
  try {
    final response = await dio.postUri<Map<String, dynamic>>(
      serverUrl.replace(pathSegments: ['api', ...endpoint.split('/')]),
      data: data,
    );
    return response.data;
  } on DioException {
    return null;
  }
}

typedef SignupCaptchaRequest = Future<String?> Function(
  TempuraCaptchaProvider provider,
  MetaResponse meta,
);

Future<SignupResult> signupWithPassword({
  required Dio dio,
  required Uri serverUrl,
  required MetaResponse meta,
  required String username,
  required String password,
  required String? invitationCode,
  required String? emailAddress,
  required String? reason,
  required SignupCaptchaRequest requestCaptcha,
}) async {
  final trimmedUsername = username.trim();
  final validationError = validateSignupUsername(trimmedUsername);
  if (trimmedUsername.isEmpty || validationError != null) {
    throw SignupFailedException(
      validationError ?? t.misskey.usernameInvalidFormat,
    );
  }
  if ((meta.emailRequiredForSignup ?? false) &&
      (emailAddress == null || emailAddress.trim().isEmpty)) {
    throw SignupFailedException(t.aria.signupEmailRequired);
  }
  if ((meta.approvalRequiredForSignup ?? false) &&
      (reason == null || reason.trim().isEmpty || reason.length > 1000)) {
    throw SignupFailedException(t.aria.signupReasonRequired);
  }

  final usernameAvailability = await _postEndpoint(
    dio,
    serverUrl,
    'username/available',
    {'username': trimmedUsername},
  );
  if (usernameAvailability?['available'] == false) {
    throw SignupFailedException(t.aria.signupUsernameUnavailable);
  }

  final trimmedEmail = emailAddress?.trim();
  if (trimmedEmail != null && trimmedEmail.isNotEmpty) {
    final emailAvailability = await _postEndpoint(
      dio,
      serverUrl,
      'email-address/available',
      {'emailAddress': trimmedEmail},
    );
    if (emailAvailability?['available'] == false) {
      throw SignupFailedException(t.aria.signupEmailUnavailable);
    }
  }

  final captchaFields = <String, dynamic>{};
  final captchaProvider = tempuraCaptchaProvider(meta);
  if (captchaProvider != null) {
    final captchaResponse = await requestCaptcha(captchaProvider, meta);
    if (captchaResponse == null || captchaResponse.isEmpty) {
      return const SignupResult(type: SignupResultType.cancelled);
    }
    captchaFields.addAll(
      signinCaptchaResponseFields(captchaProvider, captchaResponse),
    );
  }

  final trimmedInvitationCode = invitationCode?.trim();
  final trimmedReason = reason?.trim();
  final response = await dio
      .postUri<Object?>(
        serverUrl.replace(pathSegments: ['api', 'signup']),
        data: {
          'username': trimmedUsername,
          'password': password,
          'invitationCode': ?(trimmedInvitationCode?.isNotEmpty ?? false
              ? trimmedInvitationCode
              : null),
          'emailAddress': ?(trimmedEmail?.isNotEmpty ?? false
              ? trimmedEmail
              : null),
          'reason': ?(trimmedReason?.isNotEmpty ?? false
              ? trimmedReason
              : null),
          ...captchaFields,
        },
      )
      .catchError((Object error) {
        if (error is DioException) {
          throw SignupFailedException(
            _signupServerErrorMessage(error.response?.data),
          );
        }
        throw error;
      });

  final data = response.data;
  if (data is Map && data['token'] is String) {
    return SignupResult(
      type: SignupResultType.immediate,
      token: data['token'] as String,
    );
  }
  if (response.statusCode == 204) {
    final requiresEmail = meta.emailRequiredForSignup ?? false;
    final requiresApproval = meta.approvalRequiredForSignup ?? false;
    if (requiresEmail && requiresApproval) {
      return const SignupResult(type: SignupResultType.approvalAndEmailPending);
    }
    if (requiresEmail) {
      return const SignupResult(
        type: SignupResultType.emailVerificationPending,
      );
    }
    if (requiresApproval) {
      return const SignupResult(type: SignupResultType.approvalPending);
    }
  }
  throw SignupFailedException(t.aria.signupFailed);
}
