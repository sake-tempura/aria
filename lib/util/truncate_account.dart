import 'package:dio/dio.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../i18n/strings.g.dart';
import '../model/account.dart';
import '../provider/api/meta_notifier_provider.dart';
import '../provider/api/misskey_provider.dart';
import '../provider/dio_provider.dart';
import '../provider/server_url_notifier_provider.dart';
import '../provider/token_provider.dart';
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

bool _isTruncateAuthenticationError(String? message) {
  return message == 'incorrect password' || message == 'authentication failed';
}

String? _finishedToken(Map<String, dynamic> response) {
  if (response['finished'] == true) {
    return response['i'] as String?;
  }
  return null;
}

typedef SecureSigninCaptchaRequest = Future<String?> Function(
  TempuraCaptchaProvider provider,
  MetaResponse meta,
);

Future<String?> authenticateWithSigninFlow({
  required Dio dio,
  required Uri serverUrl,
  required String username,
  required String password,
  required MetaResponse meta,
  required Future<String?> Function() requestEmailCode,
  required SecureSigninCaptchaRequest requestCaptcha,
  required bool twoFactorEnabled,
  String? token,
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
    ...captchaFields,
  });
  var nativeToken = _finishedToken(signinResponse);

  if (nativeToken == null && signinResponse['next'] == 'emailCode') {
    final emailCode = await requestEmailCode();
    if (emailCode == null || emailCode.isEmpty) {
      return null;
    }
    signinResponse = await _postSigninFlow(dio, serverUrl, {
      'username': username,
      'challengeId': signinResponse['challengeId'],
      'emailCode': emailCode,
    });
    nativeToken = _finishedToken(signinResponse);
  }

  if (nativeToken == null) {
    throw UnsupportedSigninFlowException(signinResponse['next'] as String?);
  }
  return nativeToken;
}

Future<bool> truncateAccountWithSecureAuthentication(
  WidgetRef ref,
  Account account, {
  required String password,
  String? token,
  required Future<String?> Function() requestEmailCode,
  required SecureSigninCaptchaRequest requestCaptcha,
  required bool twoFactorEnabled,
}) async {
  final request = ITruncateAccountRequest(password: password, token: token);
  if ((ref.read(tokenProvider(account)) ?? '').length == 16) {
    try {
      await ref.read(misskeyProvider(account)).i.truncateAccount(request);
    } on MisskeyException catch (error) {
      if (error.info?['e'] case {'message': final String message}) {
        if (_isTruncateAuthenticationError(message)) {
          throw const SecureAuthenticationFailedException();
        }
      }
      rethrow;
    }
    return true;
  }

  // Secure endpoints reject MiAuth access tokens. Use the password re-authentication
  // to borrow a native user token for this request only; never persist it.
  final username = account.username;
  if (username == null) {
    throw StateError('Cannot truncate an account without a username');
  }
  final serverUrl = ref.read(serverUrlNotifierProvider(account.host));
  final dio = ref.read(dioProvider);

  final meta = await ref.read(metaNotifierProvider(account.host).future);
  final nativeToken = await authenticateWithSigninFlow(
    dio: dio,
    serverUrl: serverUrl,
    username: username,
    password: password,
    token: token,
    meta: meta,
    requestEmailCode: requestEmailCode,
    requestCaptcha: requestCaptcha,
    twoFactorEnabled: twoFactorEnabled,
  );
  if (nativeToken == null) {
    return false;
  }

  try {
    await dio.postUri<void>(
      serverUrl.replace(pathSegments: ['api', 'i', 'truncate-account']),
      data: {...request.toJson(), 'i': nativeToken},
    );
  } on DioException catch (error) {
    final message = switch (error.response?.data) {
      {'error': {'info': {'e': {'message': final String message}}}} => message,
      _ => null,
    };
    if (_isTruncateAuthenticationError(message)) {
      throw const SecureAuthenticationFailedException();
    }
    rethrow;
  }
  return true;
}
