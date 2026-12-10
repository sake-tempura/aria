import 'package:aria/util/captcha.dart';
import 'package:aria/util/signup_flow.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:misskey_dart/misskey_dart.dart';

void main() {
  final serverUrl = Uri.https('misskey.tld');

  (Dio, List<(String, Map<String, dynamic>)>) createDio({
    int signupStatusCode = 200,
    Object? signupData = const {'token': 'signup-token'},
  }) {
    final dio = Dio();
    final requests = <(String, Map<String, dynamic>)>[];
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final data = Map<String, dynamic>.from(options.data as Map);
          final path = options.uri.path;
          requests.add((path, data));
          if (path == '/api/username/available') {
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {'available': true},
              ),
            );
            return;
          }
          if (path == '/api/email-address/available') {
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {'available': true},
              ),
            );
            return;
          }
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: signupStatusCode,
              data: signupData,
            ),
          );
        },
      ),
    );
    return (dio, requests);
  }

  test('signup sends registration fields and captcha response', () async {
    final (dio, requests) = createDio();
    TempuraCaptchaProvider? requestedProvider;

    final result = await signupWithPassword(
      dio: dio,
      serverUrl: serverUrl,
      meta: const MetaResponse(enableTestcaptcha: true),
      username: 'new_user',
      password: 'Password123!',
      invitationCode: ' invite-code ',
      emailAddress: ' user@example.com ',
      reason: ' reason ',
      requestCaptcha: (provider, meta) async {
        requestedProvider = provider;
        return testcaptchaPassedToken;
      },
    );

    expect(result.type, SignupResultType.immediate);
    expect(result.token, 'signup-token');
    expect(requestedProvider, TempuraCaptchaProvider.testcaptcha);
    final signup = requests.singleWhere(
      (request) => request.$1 == '/api/signup',
    ).$2;
    expect(signup['username'], 'new_user');
    expect(signup['invitationCode'], 'invite-code');
    expect(signup['emailAddress'], 'user@example.com');
    expect(signup['reason'], 'reason');
    expect(signup['testcaptcha-response'], testcaptchaPassedToken);
    expect(signup['password'], 'Password123!');
  });

  test('signup captcha cancellation stops before the signup request', () async {
    final (dio, requests) = createDio();

    final result = await signupWithPassword(
      dio: dio,
      serverUrl: serverUrl,
      meta: const MetaResponse(enableTestcaptcha: true),
      username: 'new_user',
      password: 'Password123!',
      invitationCode: null,
      emailAddress: null,
      reason: null,
      requestCaptcha: (provider, meta) async => null,
    );

    expect(result.type, SignupResultType.cancelled);
    expect(
      requests.where((request) => request.$1 == '/api/signup'),
      isEmpty,
    );
  });

  test('signup maps email verification pending response', () async {
    final (dio, _) = createDio(signupStatusCode: 204, signupData: null);

    final result = await signupWithPassword(
      dio: dio,
      serverUrl: serverUrl,
      meta: const MetaResponse(emailRequiredForSignup: true),
      username: 'new_user',
      password: 'Password123!',
      invitationCode: null,
      emailAddress: 'user@example.com',
      reason: null,
      requestCaptcha: (provider, meta) async => null,
    );

    expect(result.type, SignupResultType.emailVerificationPending);
  });

  test('signup maps approval and email pending response', () async {
    final (dio, _) = createDio(signupStatusCode: 204, signupData: null);

    final result = await signupWithPassword(
      dio: dio,
      serverUrl: serverUrl,
      meta: const MetaResponse(
        emailRequiredForSignup: true,
        approvalRequiredForSignup: true,
      ),
      username: 'new_user',
      password: 'Password123!',
      invitationCode: null,
      emailAddress: 'user@example.com',
      reason: 'reason',
      requestCaptcha: (provider, meta) async => null,
    );

    expect(result.type, SignupResultType.approvalAndEmailPending);
  });

  test('signup validates Tempura username format', () {
    expect(validateSignupUsername('new_user'), isNull);
    expect(validateSignupUsername('new-user'), isNotNull);
    expect(validateSignupUsername('a' * 21), isNotNull);
  });

  test('signup password strength follows the web formula thresholds', () {
    expect(signupPasswordStrength('ab1'), lessThanOrEqualTo(0.3));
    expect(signupPasswordStrength('Password1'), greaterThan(0.3));
    expect(signupPasswordStrength('Password1234567890!'), greaterThan(0.7));
  });
}
