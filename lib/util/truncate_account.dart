import 'package:dio/dio.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../model/account.dart';
import '../provider/api/misskey_provider.dart';
import '../provider/dio_provider.dart';
import '../provider/server_url_notifier_provider.dart';
import '../provider/token_provider.dart';

class UnsupportedSigninFlowException implements Exception {
  const new(this.next);

  final String? next;

  @override
  String toString() => 'Unsupported signin flow step: ${next ?? 'unknown'}';
}

Future<Map<String, dynamic>> _postSigninFlow(
  Dio dio,
  Uri serverUrl,
  Map<String, dynamic> data,
) async {
  final response = await dio.postUri<Map<String, dynamic>>(
    serverUrl.replace(pathSegments: ['api', 'signin-flow']),
    data: data,
  );
  return response.data ?? const {};
}

String? _finishedToken(Map<String, dynamic> response) {
  if (response['finished'] == true) {
    return response['i'] as String?;
  }
  return null;
}

Future<bool> truncateAccountWithSecureAuthentication(
  WidgetRef ref,
  Account account, {
  required String password,
  String? token,
  required Future<String?> Function() requestEmailCode,
}) async {
  final request = ITruncateAccountRequest(password: password, token: token);
  if ((ref.read(tokenProvider(account)) ?? '').length == 16) {
    await ref.read(misskeyProvider(account)).i.truncateAccount(request);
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

  var signinResponse = await _postSigninFlow(dio, serverUrl, {
    'username': username,
    'password': password,
    'token': ?token,
  });
  var nativeToken = _finishedToken(signinResponse);

  if (nativeToken == null && signinResponse['next'] == 'emailCode') {
    final emailCode = await requestEmailCode();
    if (emailCode == null || emailCode.isEmpty) {
      return false;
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

  await dio.postUri<void>(
    serverUrl.replace(pathSegments: ['api', 'i', 'truncate-account']),
    data: {...request.toJson(), 'i': nativeToken},
  );
  return true;
}
