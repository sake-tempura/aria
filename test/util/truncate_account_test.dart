import 'package:aria/util/captcha.dart';
import 'package:aria/util/signin_flow.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:misskey_dart/misskey_dart.dart';

void main() {
  final serverUrl = Uri.https('misskey.tld');

  (Dio, List<Map<String, dynamic>>) createDio({
    required Map<String, dynamic> passwordResponse,
    Map<String, dynamic>? emailCodeResponse,
  }) {
    final dio = Dio();
    final requests = <Map<String, dynamic>>[];
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final data = Map<String, dynamic>.from(options.data as Map);
          requests.add(data);
          final responseData = switch (data) {
            {'challengeId': _} =>
              emailCodeResponse ?? {'finished': true, 'i': 'native-token'},
            {'token': '654321'} => {'finished': true, 'i': 'native-token'},
            _ => passwordResponse,
          };
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: responseData,
            ),
          );
        },
      ),
    );
    return (dio, requests);
  }

  test('signin flow sends the requested captcha response field', () async {
    final (dio, requests) = createDio(
      passwordResponse: {'finished': true, 'i': 'native-token'},
    );
    const meta = MetaResponse(enableTestcaptcha: true);
    TempuraCaptchaProvider? requestedProvider;

    final token = await authenticateWithSigninFlow(
      dio: dio,
      serverUrl: serverUrl,
      username: 'testuser',
      password: 'password',
      meta: meta,
      twoFactorEnabled: false,
      requestEmailCode: () async => null,
      requestCaptcha: (provider, meta) async {
        requestedProvider = provider;
        return testcaptchaPassedToken;
      },
    );

    expect(token?.token, 'native-token');
    expect(requestedProvider, TempuraCaptchaProvider.testcaptcha);
    expect(requests, hasLength(1));
    expect(requests[0]['username'], 'testuser');
    expect(requests[0]['testcaptcha-response'], testcaptchaPassedToken);
    expect(requests[0]['password'], 'password');
  });

  test('signin flow skips captcha for a two-factor account', () async {
    final (dio, requests) = createDio(
      passwordResponse: {'finished': true, 'i': 'native-token'},
    );
    var captchaRequested = false;

    final token = await authenticateWithSigninFlow(
      dio: dio,
      serverUrl: serverUrl,
      username: 'testuser',
      password: 'password',
      token: '123456',
      meta: const MetaResponse(enableTestcaptcha: true),
      twoFactorEnabled: true,
      requestEmailCode: () async => null,
      requestCaptcha: (provider, meta) async {
        captchaRequested = true;
        return testcaptchaPassedToken;
      },
    );

    expect(token?.token, 'native-token');
    expect(captchaRequested, isFalse);
    expect(requests, hasLength(1));
    expect(requests[0].containsKey('testcaptcha-response'), isFalse);
    expect(requests[0]['token'], '123456');
  });

  test(
    'signin flow stops without a password request when captcha is canceled',
    () async {
      final (dio, requests) = createDio(
        passwordResponse: {'finished': true, 'i': 'native-token'},
      );

      final token = await authenticateWithSigninFlow(
        dio: dio,
        serverUrl: serverUrl,
        username: 'testuser',
        password: 'password',
        meta: const MetaResponse(enableTestcaptcha: true),
        twoFactorEnabled: false,
        requestEmailCode: () async => null,
        requestCaptcha: (provider, meta) async => null,
      );

      expect(token, isNull);
      expect(requests, isEmpty);
    },
  );

  test('signin flow keeps the email code challenge branch', () async {
    final (dio, requests) = createDio(
      passwordResponse: {
        'finished': false,
        'next': 'emailCode',
        'challengeId': 'challenge-id',
      },
    );

    final token = await authenticateWithSigninFlow(
      dio: dio,
      serverUrl: serverUrl,
      username: 'testuser',
      password: 'password',
      meta: const MetaResponse(),
      twoFactorEnabled: false,
      requestEmailCode: () async => '123456',
      requestCaptcha: (provider, meta) async => null,
    );

    expect(token?.token, 'native-token');
    expect(requests, hasLength(2));
    expect(requests[1], {
      'username': 'testuser',
      'challengeId': 'challenge-id',
      'emailCode': '123456',
    });
  });

  test('signin flow asks for totp when the server challenges it', () async {
    final (dio, requests) = createDio(
      passwordResponse: {'finished': false, 'next': 'totp'},
    );
    var totpRequested = false;

    final token = await authenticateWithSigninFlow(
      dio: dio,
      serverUrl: serverUrl,
      username: 'testuser',
      password: 'password',
      meta: const MetaResponse(),
      twoFactorEnabled: false,
      requestEmailCode: () async => null,
      requestCaptcha: (provider, meta) async => null,
      requestTotp: () async {
        totpRequested = true;
        return '654321';
      },
    );

    expect(token?.token, 'native-token');
    expect(totpRequested, isTrue);
    expect(requests, hasLength(2));
    expect(requests[1], {
      'username': 'testuser',
      'password': 'password',
      'token': '654321',
    });
  });

  test('signin flow cancellation of a totp challenge does not retry', () async {
    final (dio, requests) = createDio(
      passwordResponse: {'finished': false, 'next': 'totp'},
    );

    final token = await authenticateWithSigninFlow(
      dio: dio,
      serverUrl: serverUrl,
      username: 'testuser',
      password: 'password',
      meta: const MetaResponse(),
      twoFactorEnabled: false,
      requestEmailCode: () async => null,
      requestCaptcha: (provider, meta) async => null,
      requestTotp: () async => null,
    );

    expect(token, isNull);
    expect(requests, hasLength(1));
  });
  test('signin flow resends and returns the login device token', () async {
    final (dio, requests) = createDio(
      passwordResponse: {
        'finished': true,
        'i': 'native-token',
        'deviceToken': 'issued-device-token',
      },
    );

    final result = await authenticateWithSigninFlow(
      dio: dio,
      serverUrl: serverUrl,
      username: 'testuser',
      password: 'password',
      meta: const MetaResponse(),
      twoFactorEnabled: false,
      deviceToken: 'known-device-token',
      requestEmailCode: () async => null,
      requestCaptcha: (provider, meta) async => null,
    );

    expect(result?.token, 'native-token');
    expect(result?.deviceToken, 'issued-device-token');
    expect(requests, hasLength(1));
    expect(requests[0]['deviceToken'], 'known-device-token');
  });

  test('signin flow resends the device token on challenge retries', () async {
    final (dio, requests) = createDio(
      passwordResponse: {'finished': false, 'next': 'totp'},
    );

    final result = await authenticateWithSigninFlow(
      dio: dio,
      serverUrl: serverUrl,
      username: 'testuser',
      password: 'password',
      meta: const MetaResponse(),
      twoFactorEnabled: false,
      deviceToken: 'known-device-token',
      requestEmailCode: () async => null,
      requestCaptcha: (provider, meta) async => null,
      requestTotp: () async => '654321',
    );

    expect(result?.token, 'native-token');
    expect(requests, hasLength(2));
    expect(requests[0]['deviceToken'], 'known-device-token');
    expect(requests[1]['deviceToken'], 'known-device-token');
  });
}
