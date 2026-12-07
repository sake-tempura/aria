import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../model/account.dart';
import '../../model/tempura/llm_settings.dart';
import '../shared_preferences_provider.dart';

part 'llm_settings_notifier_provider.g.dart';

@Riverpod(keepAlive: true)
class TempuraLlmSettingsNotifier extends _$TempuraLlmSettingsNotifier {
  @override
  TempuraLlmSettings build(Account account) {
    try {
      final value = ref.watch(sharedPreferencesProvider).getString(_key);
      return value != null
          ? TempuraLlmSettings.decode(value)
          : const TempuraLlmSettings();
    } catch (_) {
      return const TempuraLlmSettings();
    }
  }

  String get _key => 'tempuraLlmSettings/$account';

  Future<void> update(TempuraLlmSettings settings) async {
    state = settings;
    await ref
        .read(sharedPreferencesProvider)
        .setString(_key, settings.encode());
  }
}

@Riverpod(keepAlive: true)
FlutterSecureStorage secureStorage(Ref ref) => const FlutterSecureStorage();

@riverpod
class TempuraLlmApiKeyNotifier extends _$TempuraLlmApiKeyNotifier {
  @override
  FutureOr<String?> build(Account account, String baseUrl) {
    final key = _apiKeyKey(account, baseUrl);
    return ref.read(secureStorageProvider).read(key: key);
  }

  Future<void> setKey(String? apiKey) async {
    final key = _apiKeyKey(account, baseUrl);
    if (apiKey == null || apiKey.isEmpty) {
      await ref.read(secureStorageProvider).delete(key: key);
      state = const AsyncValue.data(null);
    } else {
      await ref.read(secureStorageProvider).write(key: key, value: apiKey);
      state = AsyncValue.data(apiKey);
    }
  }
}

String _apiKeyKey(Account account, String baseUrl) {
  final urlKey = base64UrlEncode(utf8.encode(baseUrl.trim()))
      .replaceAll('=', '');
  final accountKey = base64UrlEncode(utf8.encode(account.toString()))
      .replaceAll('=', '');
  return 'tempura_llm_api_key_${accountKey}_${urlKey.length > 32 ? urlKey.substring(0, 32) : urlKey}';
}
