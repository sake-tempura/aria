import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:misskey_dart/misskey_dart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../model/tempura/llm_settings.dart';
import '../../model/tempura/llm_task.dart';
import '../../util/llm_transport.dart';
import '../api/endpoints_notifier_provider.dart';
import '../api/meta_notifier_provider.dart';
import '../api/misskey_provider.dart';
import 'llm_settings_notifier_provider.dart';
import 'llm_tasks_notifier_provider.dart';

part 'llm_service_provider.g.dart';

class TempuraLlmException implements Exception {
  const new(this.message);

  final String message;

  @override
  String toString() => message;
}

bool? llmModelSupportsImageInput(NotesLlmModel model) {
  return switch (detectLlmImageInputSupport(model)) {
    LlmImageInputSupport.supported => true,
    LlmImageInputSupport.unsupported => false,
    LlmImageInputSupport.unknown => null,
  };
}

@Riverpod(keepAlive: true)
TempuraLlmService tempuraLlmService(Ref ref, Account account) {
  return TempuraLlmService(ref: ref, account: account);
}

class TempuraLlmService {
  new({required this.ref, required this.account});

  final Ref ref;
  final Account account;
  final Map<String, List<NotesLlmModel>> _modelsCache = {};

  static const _reservedAdditionalKeys = {'model', 'messages', 'stream'};

  Map<String, dynamic> _additionalParameters(TempuraLlmSettings settings) {
    final source = settings.additionalParametersJson.trim();
    if (source.isEmpty) return {};
    final Object? decoded;
    try {
      decoded = jsonDecode(source);
    } catch (_) {
      throw const TempuraLlmException('additionalParametersJson is invalid');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const TempuraLlmException(
        'additionalParametersJson must be an object',
      );
    }
    for (final key in decoded.keys) {
      if (_reservedAdditionalKeys.contains(key)) {
        throw TempuraLlmException('additionalParametersJson contains $key');
      }
    }
    return decoded;
  }

  String _baseEndpoint(String baseUrl) {
    var base = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (base.endsWith('/chat/completions')) {
      base = base.substring(0, base.length - '/chat/completions'.length);
    } else if (base.endsWith('/models')) {
      base = base.substring(0, base.length - '/models'.length);
    }
    return base;
  }

  String _apiUrl(String baseUrl, String path) {
    return '${_baseEndpoint(baseUrl)}$path';
  }

  String _modelsCacheKey(TempuraLlmSettings settings) {
    return switch (settings.mode) {
      TempuraLlmMode.server => 'server:',
      TempuraLlmMode.serverRelayedUser =>
        'relayed:${_baseEndpoint(settings.baseUrl)}',
      TempuraLlmMode.direct => 'direct:${_baseEndpoint(settings.baseUrl)}',
    };
  }

  Future<String> _requireUserApiKey(TempuraLlmSettings settings) async {
    _validateDirectBaseUrl(settings.baseUrl);
    final apiKey = await ref.read(
      tempuraLlmApiKeyNotifierProvider(account, settings.baseUrl).future,
    );
    if (apiKey == null || apiKey.isEmpty) {
      throw const TempuraLlmException('LLM API key is empty');
    }
    return apiKey;
  }

  void _validateDirectBaseUrl(String baseUrl) {
    final baseUri = Uri.tryParse(baseUrl.trim());
    if (baseUri == null ||
        !baseUri.isScheme('http') && !baseUri.isScheme('https') ||
        baseUri.host.isEmpty) {
      throw const TempuraLlmException('LLM base URL is invalid');
    }
    final host = baseUri.host.toLowerCase();
    final isLoopback =
        host == 'localhost' || host == '::1' || host.startsWith('127.');
    if (!baseUri.isScheme('https') && !isLoopback) {
      throw const TempuraLlmException('LLM base URL must use HTTPS');
    }
  }

  Future<List<NotesLlmModel>> _cachedOrFetchModels(
    TempuraLlmSettings settings,
  ) async {
    final cached = _modelsCache[_modelsCacheKey(settings)];
    if (cached != null) return cached;
    try {
      return await models();
    } catch (_) {
      return const [];
    }
  }

  NotesLlmModel? _selectModel(
    TempuraLlmSettings settings,
    List<NotesLlmModel> models,
  ) {
    if (models.isEmpty) return null;
    final configuredModel = settings.model.trim();
    if (settings.mode == TempuraLlmMode.server && configuredModel.isEmpty) {
      for (final model in models) {
        if (model.isServerModel ?? false) return model;
      }
      return models.first;
    }
    final effectiveModel = configuredModel.isEmpty
        ? 'gpt-4o-mini'
        : configuredModel;
    for (final model in models) {
      if (model.id == effectiveModel) return model;
    }
    return null;
  }

  LlmImageInputSupport _effectiveImageInputSupport(
    TempuraLlmSettings settings,
    List<NotesLlmModel> models,
  ) {
    if (settings.assumeImageInputCapable) {
      return LlmImageInputSupport.supported;
    }
    final selected = _selectModel(settings, models);
    if (selected != null) {
      final support = detectLlmImageInputSupport(selected);
      if (support != LlmImageInputSupport.unknown) return support;
    }
    final effectiveModel = settings.model.trim().isEmpty
        ? 'gpt-4o-mini'
        : settings.model.trim();
    return detectLlmImageInputSupport(NotesLlmModel(id: effectiveModel));
  }

  Future<String?> _imageUrlAsDataUrl(
    String uri, {
    CancelToken? cancelToken,
  }) async {
    if (uri.startsWith('data:image/')) return uri;
    final parsed = Uri.tryParse(uri);
    if (parsed == null ||
        !parsed.isScheme('http') && !parsed.isScheme('https')) {
      return null;
    }
    try {
      final response = await Dio().get<List<int>>(
        uri,
        cancelToken: cancelToken,
        options: Options(
          responseType: ResponseType.bytes,
          receiveTimeout: const Duration(seconds: 20),
        ),
      );
      final bytes = response.data;
      if (bytes == null || bytes.isEmpty) return null;
      final contentType =
          response.headers.value('content-type')?.split(';').firstOrNull ??
          'image/jpeg';
      return 'data:$contentType;base64,${base64Encode(bytes)}';
    } on DioException catch (error) {
      if (error.type == DioExceptionType.cancel) rethrow;
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<List<String>> _directImageDataUrls(
    TempuraLlmSettings settings,
    List<String>? fileUris, {
    CancelToken? cancelToken,
  }) async {
    if (!settings.useMedia || fileUris == null || fileUris.isEmpty) {
      return const [];
    }
    final models = _modelsCache[_modelsCacheKey(settings)] ?? const [];
    if (_effectiveImageInputSupport(settings, models) ==
        LlmImageInputSupport.unsupported) {
      return const [];
    }
    final result = <String>[];
    for (final uri in fileUris.take(4)) {
      final dataUrl = await _imageUrlAsDataUrl(uri, cancelToken: cancelToken);
      if (dataUrl != null) result.add(dataUrl);
    }
    return result;
  }

  bool _serverImageInputAllowed(
    TempuraLlmSettings settings,
    List<String>? fileUris,
  ) {
    if (!settings.useMedia || fileUris == null || fileUris.isEmpty) {
      return false;
    }
    if (settings.mode == TempuraLlmMode.server) return true;
    final models = _modelsCache[_modelsCacheKey(settings)] ?? const [];
    return _effectiveImageInputSupport(settings, models) !=
        LlmImageInputSupport.unsupported;
  }

  Future<int> inputCharBudget() async {
    final settings = ref.read(tempuraLlmSettingsNotifierProvider(account));
    final models = await _cachedOrFetchModels(settings);
    final selected = _selectModel(settings, models);
    final maxBudget = settings.mode == TempuraLlmMode.direct
        ? maxDirectLlmInputCharBudget
        : maxLlmInputCharBudget;
    return llmInputCharBudgetFromContextWindow(
      detectLlmContextWindow(selected ?? NotesLlmModel(id: settings.model)),
      maxBudget: maxBudget,
    );
  }

  bool _isCanceled(CancelToken? cancelToken) =>
      cancelToken?.isCancelled ?? false;

  DioException _cancelException() => DioException(
    requestOptions: RequestOptions(),
    type: DioExceptionType.cancel,
    error: 'cancelled',
  );

  Future<void> _cancelServerJob(Misskey misskey, String jobId) async {
    try {
      await misskey.notes.llmJobsCancel(
        NotesLlmJobsCancelRequest(jobId: jobId),
      );
    } catch (_) {}
  }

  Future<Map<String, dynamic>> _generateViaServerJob({
    required String text,
    required String prompt,
    required String? purpose,
    required String? expectedDestinationId,
    required List<String>? fileUris,
    CancelToken? cancelToken,
  }) async {
    final misskey = ref.read(misskeyProvider(account));
    final created = await misskey.notes.llmJobsCreate(
      NotesLlmJobsCreateRequest(
        text: text,
        prompt: prompt,
        purpose: purpose,
        expectedDestinationId: expectedDestinationId,
        fileUris: fileUris,
      ),
      cancelToken: cancelToken,
    );
    var job = created.job;
    final deadline = DateTime.now().add(const Duration(minutes: 5));
    while (true) {
      switch (job.status) {
        case NotesLlmJobStatus.succeeded:
          final result = job.result;
          if (result == null) {
            throw const TempuraLlmException('LLM job result is empty');
          }
          return result;
        case NotesLlmJobStatus.failed:
          throw TempuraLlmException(
            job.errorMessage ?? job.errorCode ?? 'LLM job failed',
          );
        case NotesLlmJobStatus.canceled:
          throw const TempuraLlmException('LLM job was canceled');
        case NotesLlmJobStatus.expired:
          throw const TempuraLlmException('LLM job expired');
        case NotesLlmJobStatus.queued || NotesLlmJobStatus.running || null:
          break;
      }
      if (DateTime.now().isAfter(deadline)) {
        unawaited(_cancelServerJob(misskey, job.id));
        throw const TempuraLlmException('LLM job timed out');
      }
      try {
        job = (await misskey.notes.llmJobsShow(
          NotesLlmJobsShowRequest(jobId: job.id),
          cancelToken: cancelToken,
        )).job;
      } on DioException catch (error) {
        if (error.type == DioExceptionType.cancel) {
          unawaited(_cancelServerJob(misskey, job.id));
        }
        rethrow;
      }
      if (job.status == NotesLlmJobStatus.queued ||
          job.status == NotesLlmJobStatus.running ||
          job.status == null) {
        await Future<void>.delayed(const Duration(seconds: 2));
      }
      if (_isCanceled(cancelToken)) {
        unawaited(_cancelServerJob(misskey, job.id));
        throw _cancelException();
      }
    }
  }

  void _recordLocalTask({
    required TempuraLlmSettings settings,
    required String? purpose,
    required TempuraLlmTaskStatus status,
    required String inputPreview,
    String? result,
    String? error,
  }) {
    unawaited(
      Future(() async {
        try {
          await ref
              .read(tempuraLlmTasksNotifierProvider(account).notifier)
              .record(
                purpose: purpose ?? 'unknown',
                mode: settings.mode.name,
                status: status,
                inputPreview: inputPreview,
                result: result,
                error: error,
              );
        } catch (_) {}
      }),
    );
  }

  Future<String> generate({
    required String text,
    required String prompt,
    String? purpose,
    List<String>? fileUris,
    CancelToken? cancelToken,
    void Function()? verifyBeforeSend,
  }) async {
    final settings = ref.read(tempuraLlmSettingsNotifierProvider(account));
    try {
      final result = await _generateWithSettings(
        text: text,
        prompt: prompt,
        purpose: purpose,
        fileUris: fileUris,
        cancelToken: cancelToken,
        verifyBeforeSend: verifyBeforeSend,
      );
      if (isUserConfiguredLlmMode(settings.mode)) {
        _recordLocalTask(
          settings: settings,
          purpose: purpose,
          status: TempuraLlmTaskStatus.succeeded,
          inputPreview: text,
          result: result,
        );
      }
      return result;
    } catch (error) {
      if (isUserConfiguredLlmMode(settings.mode)) {
        final canceled =
            error is DioException && error.type == DioExceptionType.cancel;
        _recordLocalTask(
          settings: settings,
          purpose: purpose,
          status: canceled
              ? TempuraLlmTaskStatus.canceled
              : TempuraLlmTaskStatus.failed,
          inputPreview: text,
          error: error.toString(),
        );
      }
      rethrow;
    }
  }

  Future<String> _generateWithSettings({
    required String text,
    required String prompt,
    String? purpose,
    List<String>? fileUris,
    CancelToken? cancelToken,
    void Function()? verifyBeforeSend,
  }) async {
    final settings = ref.read(tempuraLlmSettingsNotifierProvider(account));
    if (settings.privacyAcknowledgedAt == null) {
      throw const TempuraLlmException('LLM privacy is not acknowledged');
    }
    final wrappedText = wrapLlmUserContent(text);
    final systemInstruction = buildDirectLlmSystemInstruction(
      prompt: prompt,
      locale: t.$meta.locale.languageTag,
    );
    switch (settings.mode) {
      case TempuraLlmMode.server:
        final meta = await ref.read(metaNotifierProvider(account.host).future);
        final sendImages = _serverImageInputAllowed(settings, fileUris);
        verifyBeforeSend?.call();
        final endpoints = await ref.read(
          endpointsNotifierProvider(account.host).future,
        );
        if (endpoints.contains('notes/llm-jobs/create')) {
          final response = await _generateViaServerJob(
            text: wrappedText,
            prompt: systemInstruction,
            purpose: purpose,
            expectedDestinationId: meta.serverOpenAIDestinationId,
            fileUris: sendImages ? fileUris!.take(4).toList() : null,
            cancelToken: cancelToken,
          );
          return _extractContent(response);
        }
        final response = await ref
            .read(misskeyProvider(account))
            .notes
            .llmGen(
              NotesLlmGenRequest(
                text: wrappedText,
                prompt: systemInstruction,
                model: settings.model.isEmpty ? null : settings.model,
                purpose: purpose == 'note-translation' ? 'other' : purpose,
                expectedDestinationId: meta.serverOpenAIDestinationId,
                fileUris: sendImages ? fileUris!.take(4).toList() : null,
              ),
              cancelToken: cancelToken,
            );
        return _extractContent(response);
      case TempuraLlmMode.serverRelayedUser:
        if (settings.serverRelayedAcknowledgedAt == null) {
          throw const TempuraLlmException(
            'Server-relayed LLM privacy is not acknowledged',
          );
        }
        final apiKey = await _requireUserApiKey(settings);
        final sendImages = _serverImageInputAllowed(settings, fileUris);
        verifyBeforeSend?.call();
        final response = await ref
            .read(misskeyProvider(account))
            .notes
            .llmGen(
              NotesLlmGenRequest(
                text: wrappedText,
                prompt: systemInstruction,
                baseUrl: _baseEndpoint(settings.baseUrl),
                apiKey: apiKey,
                model: settings.model,
                purpose: purpose,
                fileUris: sendImages ? fileUris!.take(4).toList() : null,
              ),
              cancelToken: cancelToken,
            );
        return _extractContent(response);
      case TempuraLlmMode.direct:
        final apiKey = await _requireUserApiKey(settings);
        void verifyTransportUnchanged() {
          final current = ref.read(tempuraLlmSettingsNotifierProvider(account));
          final currentApiKey = ref
              .read(tempuraLlmApiKeyNotifierProvider(account, settings.baseUrl))
              .asData
              ?.value;
          if (current.mode != settings.mode ||
              current.baseUrl != settings.baseUrl ||
              current.privacyAcknowledgedAt != settings.privacyAcknowledgedAt ||
              current.serverRelayedAcknowledgedAt !=
                  settings.serverRelayedAcknowledgedAt ||
              currentApiKey != apiKey) {
            throw StateError('LLM transport settings changed');
          }
        }

        final imageDataUrls = await _directImageDataUrls(
          settings,
          fileUris,
          cancelToken: cancelToken,
        );
        final userContent = [
          {'type': 'text', 'text': wrappedText},
          for (final uri in imageDataUrls)
            {
              'type': 'image_url',
              'image_url': {'url': uri},
            },
        ];
        final dio = Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 20),
            headers: {'authorization': 'Bearer $apiKey'},
          ),
        );
        final response = await withLlmRetry(
          request: (cancelToken) => dio.post<Map<String, dynamic>>(
            _apiUrl(settings.baseUrl, '/chat/completions'),
            cancelToken: cancelToken,
            data: {
              'model': settings.model.trim().isEmpty
                  ? 'gpt-4o-mini'
                  : settings.model.trim(),
              'messages': [
                {'role': 'system', 'content': systemInstruction},
                {'role': 'user', 'content': userContent},
              ],
              if (settings.temperature != null)
                'temperature': settings.temperature,
              if (settings.maxOutputTokens != null &&
                  settings.maxOutputTokens! > 0)
                'max_tokens': settings.maxOutputTokens,
              if (settings.topP != null) 'top_p': settings.topP,
              if (settings.presencePenalty != null)
                'presence_penalty': settings.presencePenalty,
              if (settings.frequencyPenalty != null)
                'frequency_penalty': settings.frequencyPenalty,
              if (settings.seed != null) 'seed': settings.seed,
              if (settings.reasoningEffort.trim().isNotEmpty)
                'reasoning_effort': settings.reasoningEffort,
              ..._additionalParameters(settings),
            },
          ),
          idempotent: false,
          totalTimeout: const Duration(minutes: 2),
          callerCancelToken: cancelToken,
          verifyBeforeAttempt: () {
            verifyTransportUnchanged();
            verifyBeforeSend?.call();
          },
        );
        final data = response.data;
        if (data == null) {
          throw const TempuraLlmException('Empty LLM response');
        }
        return _extractContent(data);
    }
  }

  Future<List<NotesLlmModel>> models({CancelToken? cancelToken}) async {
    final settings = ref.read(tempuraLlmSettingsNotifierProvider(account));
    List<NotesLlmModel> store(List<NotesLlmModel> models) {
      _modelsCache[_modelsCacheKey(settings)] = models;
      return models;
    }

    switch (settings.mode) {
      case TempuraLlmMode.server:
        final response = await ref
            .read(misskeyProvider(account))
            .notes
            .llmModels(const NotesLlmModelsRequest(), cancelToken: cancelToken);
        return store(response.models);
      case TempuraLlmMode.serverRelayedUser:
        if (settings.serverRelayedAcknowledgedAt == null) {
          throw const TempuraLlmException(
            'Server-relayed LLM privacy is not acknowledged',
          );
        }
        final apiKey = await _requireUserApiKey(settings);
        final response = await ref
            .read(misskeyProvider(account))
            .notes
            .llmModels(
              NotesLlmModelsRequest(
                baseUrl: _baseEndpoint(settings.baseUrl),
                apiKey: apiKey,
              ),
              cancelToken: cancelToken,
            );
        return store(response.models);
      case TempuraLlmMode.direct:
        _validateDirectBaseUrl(settings.baseUrl);
        final apiKey = await ref.read(
          tempuraLlmApiKeyNotifierProvider(account, settings.baseUrl).future,
        );
        final dio = Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 20),
            headers: {
              if (apiKey != null && apiKey.isNotEmpty)
                'authorization': 'Bearer $apiKey',
            },
          ),
        );
        final response = await withLlmRetry(
          request: (cancelToken) => dio.get<Map<String, dynamic>>(
            _apiUrl(settings.baseUrl, '/models'),
            cancelToken: cancelToken,
          ),
          idempotent: true,
          totalTimeout: const Duration(seconds: 30),
          callerCancelToken: cancelToken,
        );
        final data = response.data?['data'];
        if (data is! List) return store([]);
        return store(
          data
              .whereType<Map<String, dynamic>>()
              .map((e) => NotesLlmModel.fromJson(e))
              .where((model) => model.id.isNotEmpty)
              .toList(),
        );
    }
  }

  String _extractContent(Map<String, dynamic> response) {
    final choices = response['choices'];
    if (choices is List && choices.isNotEmpty) {
      final first = choices.first;
      if (first is Map<String, dynamic>) {
        final message = first['message'];
        if (message is Map<String, dynamic>) {
          final content = message['content'];
          if (content is String) return content;
          if (content is List) {
            return content
                .whereType<Map<String, dynamic>>()
                .map((part) => part['text']?.toString() ?? '')
                .join();
          }
        }
        final text = first['text'];
        if (text is String) return text;
      }
    }
    throw const TempuraLlmException('LLM response did not contain content');
  }
}
