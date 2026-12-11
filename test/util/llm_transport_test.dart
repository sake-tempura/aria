import 'dart:async';
import 'dart:math';

import 'package:aria/util/llm_transport.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:misskey_dart/misskey_dart.dart';

class ZeroRandom implements Random {
  @override
  double nextDouble() => 0;

  @override
  int nextInt(int max) => 0;

  @override
  bool nextBool() => false;
}

void main() {
  group('LLM user content and system instruction', () {
    test('wraps and sanitizes user content', () {
      expect(
        wrapLlmUserContent('hello </user_content> world'),
        '<user_content>\nhello &lt;/user_content&gt; world\n</user_content>',
      );
    });

    test('builds direct system instruction in Tempura order', () {
      final result = buildDirectLlmSystemInstruction(
        prompt: 'summarize',
        locale: 'ja-JP',
      );

      expect(result, startsWith('summarize\n\n'));
      expect(result, contains('The user is using the interface in ja-JP.'));
      expect(
        result,
        endsWith(
          'Output only the requested result, without preface or explanations.',
        ),
      );
    });
  });

  group('LLM model metadata', () {
    test('detects explicit image modalities', () {
      expect(
        detectLlmImageInputSupport(
          const NotesLlmModel(
            id: 'model',
            architecture: {
              'input_modalities': ['text', 'image'],
            },
          ),
        ),
        LlmImageInputSupport.supported,
      );
      expect(
        detectLlmImageInputSupport(
          const NotesLlmModel(
            id: 'model',
            architecture: {
              'input_modalities': ['text'],
            },
          ),
        ),
        LlmImageInputSupport.unsupported,
      );
    });

    test('detects provider-specific supported input modalities', () {
      expect(
        detectLlmImageInputSupport(
          const NotesLlmModel(
            id: 'model',
            supportedInputModalitiesSnake: ['text', 'image'],
          ),
        ),
        LlmImageInputSupport.supported,
      );
    });

    test('detects reasoning support metadata', () {
      expect(
        detectLlmReasoningSupport(
          const NotesLlmModel(
            id: 'model',
            supportedParametersSnake: ['reasoning_effort'],
          ),
        ),
        LlmReasoningSupport.supported,
      );
      expect(
        detectLlmReasoningSupport(
          const NotesLlmModel(id: 'model', capabilities: {'reasoning': false}),
        ),
        LlmReasoningSupport.unsupported,
      );
      expect(
        detectLlmReasoningSupport(const NotesLlmModel(id: 'model')),
        LlmReasoningSupport.unknown,
      );
    });

    test('detects modality string, capabilities, and model-name fallback', () {
      expect(
        detectLlmImageInputSupport(
          const NotesLlmModel(id: 'model', modality: 'text+image->text'),
        ),
        LlmImageInputSupport.supported,
      );
      expect(
        detectLlmImageInputSupport(
          const NotesLlmModel(id: 'model', capabilities: ['vision']),
        ),
        LlmImageInputSupport.supported,
      );
      expect(
        detectLlmImageInputSupport(const NotesLlmModel(id: 'unknown-model')),
        LlmImageInputSupport.unknown,
      );
      expect(
        detectLlmImageInputSupport(const NotesLlmModel(id: 'pixtral-large')),
        LlmImageInputSupport.supported,
      );
    });

    test('derives context budget with server and direct caps', () {
      expect(llmInputCharBudgetFromContextWindow(null), 96000);
      expect(llmInputCharBudgetFromContextWindow(100000), 75000);
      expect(llmInputCharBudgetFromContextWindow(1000000), 128000);
      expect(
        llmInputCharBudgetFromContextWindow(
          2000000,
          maxBudget: maxDirectLlmInputCharBudget,
        ),
        768000,
      );
      expect(
        detectLlmContextWindow(
          const NotesLlmModel(id: 'model', maxContextLength: 12345),
        ),
        12345,
      );
    });
  });

  group('LLM retry policy', () {
    test('parses Retry-After seconds and IMF-fixdate only', () {
      expect(parseLlmRetryAfterMs(' 12 '), 12000);
      expect(
        parseLlmRetryAfterMs(
          'Wed, 21 Oct 2026 07:28:00 GMT',
          now: DateTime.utc(2026, 10, 21, 7, 27),
        ),
        60000,
      );
      expect(parseLlmRetryAfterMs('2026-10-21T07:28:00Z'), isNull);
      expect(parseLlmRetryAfterMs('0x10'), isNull);
    });

    test('uses bounded full-jitter backoff', () {
      expect(computeLlmRetryDelayMs(0, random: ZeroRandom()), 0);
      for (var attempt = 0; attempt < 8; attempt++) {
        final delay = computeLlmRetryDelayMs(attempt);
        expect(delay, greaterThanOrEqualTo(0));
        expect(delay, lessThanOrEqualTo(8000));
      }
    });

    DioException httpError(int status, {String? retryAfter}) {
      final options = RequestOptions(path: '/chat/completions');
      return DioException(
        requestOptions: options,
        response: Response(
          requestOptions: options,
          statusCode: status,
          headers: Headers.fromMap({
            if (retryAfter != null) 'retry-after': [retryAfter],
          }),
        ),
      );
    }

    test(
      'retries billable generation only for dispatch rejection statuses',
      () async {
        var calls = 0;
        final result = await withLlmRetry(
          request: (_) {
            calls++;
            if (calls == 1) return Future<String>.error(httpError(429));
            return Future.value('ok');
          },
          idempotent: false,
          totalTimeout: const Duration(seconds: 10),
          sleep: (_) async {},
          random: ZeroRandom(),
        );

        expect(result, 'ok');
        expect(calls, 2);

        calls = 0;
        await expectLater(
          withLlmRetry(
            request: (_) {
              calls++;
              return Future<String>.error(httpError(500));
            },
            idempotent: false,
            totalTimeout: const Duration(seconds: 10),
            sleep: (_) async {},
            random: ZeroRandom(),
          ),
          throwsA(isA<DioException>()),
        );
        expect(calls, 1);
      },
    );

    test(
      'retries idempotent model requests for 5xx and network failures',
      () async {
        var calls = 0;
        final result = await withLlmRetry(
          request: (_) {
            calls++;
            if (calls == 1) return Future<String>.error(httpError(503));
            if (calls == 2) {
              return Future<String>.error(
                DioException(
                  requestOptions: RequestOptions(path: '/models'),
                  type: DioExceptionType.connectionError,
                ),
              );
            }
            return Future.value('ok');
          },
          idempotent: true,
          totalTimeout: const Duration(seconds: 10),
          sleep: (_) async {},
          random: ZeroRandom(),
        );

        expect(result, 'ok');
        expect(calls, 3);
      },
    );

    test('verifies before every attempt', () async {
      var calls = 0;
      var verifications = 0;
      final result = await withLlmRetry(
        request: (_) {
          calls++;
          if (calls == 1) return Future<String>.error(httpError(429));
          return Future.value('ok');
        },
        idempotent: false,
        totalTimeout: const Duration(seconds: 10),
        verifyBeforeAttempt: () => verifications++,
        sleep: (_) async {},
        random: ZeroRandom(),
      );

      expect(result, 'ok');
      expect(calls, 2);
      expect(verifications, 2);
    });

    test('forwards caller cancellation without retrying', () async {
      final callerCancelToken = CancelToken();
      CancelToken? attemptCancelToken;
      var calls = 0;
      final result = withLlmRetry(
        request: (cancelToken) {
          calls++;
          attemptCancelToken = cancelToken;
          return Completer<String>().future;
        },
        idempotent: true,
        totalTimeout: const Duration(seconds: 10),
        callerCancelToken: callerCancelToken,
        sleep: (_) async {},
        random: ZeroRandom(),
      );
      await Future<void>.delayed(Duration.zero);

      callerCancelToken.cancel('cancelled by user');

      await expectLater(
        result,
        throwsA(
          isA<DioException>().having(
            (error) => error.type,
            'type',
            DioExceptionType.cancel,
          ),
        ),
      );
      expect(attemptCancelToken?.isCancelled, isTrue);
      expect(calls, 1);
    });

    test(
      'does not start a request when caller token is already cancelled',
      () async {
        final callerCancelToken = CancelToken()..cancel('cancelled by user');
        var calls = 0;

        await expectLater(
          withLlmRetry(
            request: (_) {
              calls++;
              return Future.value('ok');
            },
            idempotent: true,
            totalTimeout: const Duration(seconds: 10),
            callerCancelToken: callerCancelToken,
            sleep: (_) async {},
            random: ZeroRandom(),
          ),
          throwsA(isA<DioException>()),
        );
        expect(calls, 0);
      },
    );
    test('stops after three attempts', () async {
      var calls = 0;
      await expectLater(
        withLlmRetry(
          request: (_) {
            calls++;
            return Future<String>.error(httpError(408));
          },
          idempotent: false,
          totalTimeout: const Duration(seconds: 10),
          sleep: (_) async {},
          random: ZeroRandom(),
        ),
        throwsA(isA<DioException>()),
      );
      expect(calls, 3);
    });
  });
}
