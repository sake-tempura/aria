import 'package:dio/dio.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../model/account.dart';
import '../provider/api/meta_notifier_provider.dart';
import '../provider/api/misskey_provider.dart';
import '../provider/dio_provider.dart';
import '../provider/server_url_notifier_provider.dart';
import '../provider/shared_preferences_provider.dart';
import '../provider/token_provider.dart';
import 'login_device_token.dart';
import 'signin_flow.dart';

bool _isTruncateAuthenticationError(String? message) {
  return message == 'incorrect password' || message == 'authentication failed';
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
  final signinResult = await authenticateWithSigninFlow(
    dio: dio,
    serverUrl: serverUrl,
    username: username,
    password: password,
    token: token,
    deviceToken: getLoginDeviceToken(
      ref.read(sharedPreferencesProvider),
      serverUrl,
    ),
    meta: meta,
    requestEmailCode: requestEmailCode,
    requestCaptcha: requestCaptcha,
    twoFactorEnabled: twoFactorEnabled,
  );
  if (signinResult == null) {
    return false;
  }
  await saveLoginDeviceToken(
    ref.read(sharedPreferencesProvider),
    serverUrl,
    signinResult.deviceToken,
  );
  final nativeToken = signinResult.token;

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
