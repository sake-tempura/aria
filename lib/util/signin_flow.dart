import 'package:dio/dio.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../i18n/strings.g.dart';
import 'captcha.dart';

class UnsupportedSigninFlowException implements Exception {
  const new(this.next);

  final String? next;

  @override
  String toString() =>
      '${t.aria.unsupportedSecureSigninFlow} (${next ?? 'unknown'})';
}

class SecureAuthenticationFailedException implements Exception {
  const new();

  @override
  String toString() => t.aria.secureAuthenticationFailed;
}

class const SigninFlowResult({
  required final String token,
  final String? deviceToken,
});

Future<Map<String, dynamic>> _postSigninFlow(
  Dio dio,
  Uri serverUrl,
  Map<String, dynamic> data,
) async {
  try {
    final response = await dio.postUri<Map<String, dynamic>>(
      serverUrl.replace(pathSegments: ['api', 'signin-flow']),
      data: data,
    );
    return response.data ?? const {};
  } on DioException catch (error) {
    final errorId = switch (error.response?.data) {
      {'error': {'id': final String id}} => id,
      _ => null,
    };
    if (errorId
        case '932c904e-9460-45b7-9ce6-7ed33be7eb2c' ||
            'cdf1235b-ac71-46d4-a3a6-84ccce48df6f' ||
            'b3fddf43-a0d3-41f3-9ca9-8de701a6f418') {
      throw const SecureAuthenticationFailedException();
    }
    rethrow;
  }
}

SigninFlowResult? _finishedResult(Map<String, dynamic> response) {
  if (response['finished'] == true && response['i'] is String) {
    return SigninFlowResult(
      token: response['i'] as String,
      deviceToken: response['deviceToken'] as String?,
    );
  }
  return null;
}

typedef SecureSigninCaptchaRequest = Future<String?> Function(
  TempuraCaptchaProvider provider,
  MetaResponse meta,
);

Future<SigninFlowResult?> authenticateWithSigninFlow({
  required Dio dio,
  required Uri serverUrl,
  required String username,
  required String password,
  required MetaResponse meta,
  required Future<String?> Function() requestEmailCode,
  required SecureSigninCaptchaRequest requestCaptcha,
  required bool twoFactorEnabled,
  String? token,
  String? deviceToken,
  Future<String?> Function()? requestTotp,
}) async {
  // signin-flow requires captcha in the same password request. Probing first
  // would consume the endpoint's short-interval request budget.
  final captchaFields = <String, dynamic>{};
  if (!twoFactorEnabled) {
    final captchaProvider = tempuraCaptchaProvider(meta);
    if (captchaProvider != null) {
      final captchaResponse = await requestCaptcha(captchaProvider, meta);
      if (captchaResponse == null || captchaResponse.isEmpty) {
        return null;
      }
      captchaFields.addAll(
        signinCaptchaResponseFields(captchaProvider, captchaResponse),
      );
    }
  }

  var signinResponse = await _postSigninFlow(dio, serverUrl, {
    'username': username,
    'password': password,
    'token': ?token,
    'deviceToken': ?deviceToken,
    ...captchaFields,
  });
  var result = _finishedResult(signinResponse);

  if (result == null &&
      signinResponse['next'] == 'totp' &&
      requestTotp != null) {
    final totp = await requestTotp();
    if (totp == null || totp.isEmpty) {
      return null;
    }
    signinResponse = await _postSigninFlow(dio, serverUrl, {
      'username': username,
      'password': password,
      'token': totp,
      'deviceToken': ?deviceToken,
    });
    result = _finishedResult(signinResponse);
  }

  if (result == null && signinResponse['next'] == 'emailCode') {
    final emailCode = await requestEmailCode();
    if (emailCode == null || emailCode.isEmpty) {
      return null;
    }
    signinResponse = await _postSigninFlow(dio, serverUrl, {
      'username': username,
      'challengeId': signinResponse['challengeId'],
      'emailCode': emailCode,
      'deviceToken': ?deviceToken,
    });
    result = _finishedResult(signinResponse);
  }

  if (result == null) {
    throw UnsupportedSigninFlowException(signinResponse['next'] as String?);
  }
  return result;
}
