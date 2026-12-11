import 'package:aria/model/account.dart';
import 'package:aria/model/tempura/llm_settings.dart';
import 'package:aria/provider/api/misskey_provider.dart';
import 'package:aria/provider/llm/llm_service_provider.dart';
import 'package:aria/provider/llm/llm_settings_notifier_provider.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:misskey_dart/misskey_dart.dart';

void main() {
  const account = Account(host: 'misskey.tld', username: 'testuser');
  final acknowledgedAt = DateTime.utc(2026);
  const baseUrl = 'https://llm.example/v1/chat/completions';
  final relayedSettings = TempuraLlmSettings(
    mode: TempuraLlmMode.serverRelayedUser,
    baseUrl: baseUrl,
    model: 'user-model',
    temperature: 0.2,
    privacyAcknowledgedAt: acknowledgedAt,
    serverRelayedAcknowledgedAt: acknowledgedAt,
    assumeImageInputCapable: true,
  );

  ProviderContainer createContainer(Dio dio) {
    return ProviderContainer.test(
      overrides: [
        tempuraLlmSettingsNotifierProvider(account)
            .overrideWithValue(relayedSettings),
        tempuraLlmApiKeyNotifierProvider(
          account,
          baseUrl,
        ).overrideWithBuild((_, _) => 'user-api-key'),
        misskeyProvider(account).overrideWithValue(
          Misskey(serverUrl: Uri.https(account.host), dio: dio),
        ),
      ],
    );
  }

  test(
    'server-relayed mode relays user connection without direct parameters',
    () async {
      final dio = Dio();
      final dioAdapter = DioAdapter(dio: dio);
      final expectedPrompt = tempuraLlmPromptWithSystem(
        relayedSettings,
        'summarize',
      );
      dioAdapter.onPost(
        'notes/llm-gen',
        (server) => server.reply(200, {
          'choices': [
            {
              'message': {'content': 'generated'},
            },
          ],
        }),
        data: {
          'text': 'note text',
          'prompt': expectedPrompt,
          'baseUrl': 'https://llm.example/v1',
          'apiKey': 'user-api-key',
          'model': 'user-model',
          'purpose': 'summary',
          'fileUris': ['https://misskey.tld/files/image.png'],
        },
      );
      final container = createContainer(dio);
      addTearDown(container.dispose);

      final result = await container
          .read(tempuraLlmServiceProvider(account))
          .generate(
            text: 'note text',
            prompt: 'summarize',
            purpose: 'summary',
            fileUris: const ['https://misskey.tld/files/image.png'],
          );

      expect(result, 'generated');
    },
  );

  test(
    'server-relayed mode fetches models through the Misskey server',
    () async {
      final dio = Dio();
      final dioAdapter = DioAdapter(dio: dio);
      dioAdapter.onPost(
        'notes/llm-models',
        (server) => server.reply(200, {
          'models': [
            {'id': 'user-model'},
          ],
        }),
        data: {'baseUrl': 'https://llm.example/v1', 'apiKey': 'user-api-key'},
      );
      final container = createContainer(dio);
      addTearDown(container.dispose);

      final models = await container
          .read(tempuraLlmServiceProvider(account))
          .models();

      expect(models.map((model) => model.id), ['user-model']);
    },
  );

  test(
    'server-relayed mode requires its own privacy acknowledgement',
    () async {
      final dio = Dio();
      DioAdapter(dio: dio);
      final container = ProviderContainer.test(
        overrides: [
          tempuraLlmSettingsNotifierProvider(account).overrideWithValue(
            relayedSettings.copyWith(serverRelayedAcknowledgedAt: null),
          ),
          tempuraLlmApiKeyNotifierProvider(
            account,
            baseUrl,
          ).overrideWithBuild((_, _) => 'user-api-key'),
          misskeyProvider(account).overrideWithValue(
            Misskey(serverUrl: Uri.https(account.host), dio: dio),
          ),
        ],
      );
      addTearDown(container.dispose);

      await expectLater(
        container
            .read(tempuraLlmServiceProvider(account))
            .generate(text: 'note text', prompt: 'summarize'),
        throwsA(
          isA<TempuraLlmException>().having(
            (error) => error.message,
            'message',
            'Server-relayed LLM privacy is not acknowledged',
          ),
        ),
      );
    },
  );

  test('llm settings preserve server-relayed acknowledgement', () {
    final decoded = TempuraLlmSettings.decode(relayedSettings.encode());

    expect(decoded.mode, TempuraLlmMode.serverRelayedUser);
    expect(decoded.serverRelayedAcknowledgedAt, acknowledgedAt);
    expect(isUserConfiguredLlmMode(decoded.mode), isTrue);
  });

  test('llm settings preserve prompt overrides', () {
    final settings = relayedSettings.copyWith(
      promptOverrides: const {
        tempuraLlmSystemPromptKey: 'custom system',
        tempuraLlmNoteLongPromptKey: 'custom transform',
      },
    );
    final decoded = TempuraLlmSettings.decode(settings.encode());

    expect(decoded.promptOverrides, settings.promptOverrides);
    expect(
      tempuraLlmPrompt(decoded, tempuraLlmSystemPromptKey),
      'custom system',
    );
    expect(
      tempuraLlmPromptWithSystem(decoded, 'purpose prompt'),
      'purpose prompt\n\ncustom system',
    );
  });

  test('llm prompt falls back to Tempura defaults', () {
    const settings = TempuraLlmSettings();

    expect(
      tempuraLlmPrompt(settings, tempuraLlmNoteLongPromptKey),
      '以下の文章を長文にしてください。',
    );
    expect(tempuraLlmPrompt(settings, tempuraLlmNoteCustomPromptKey), isEmpty);
  });
}
