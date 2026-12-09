import 'dart:convert';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../model/external_info_settings.dart';
import 'shared_preferences_provider.dart';

part 'external_info_settings_notifier_provider.g.dart';

@Riverpod(keepAlive: true)
class ExternalInfoSettingsNotifier extends _$ExternalInfoSettingsNotifier {
  @override
  ExternalInfoSettings build() {
    final value = ref.watch(sharedPreferencesProvider).getString(_key);
    if (value != null) {
      try {
        return ExternalInfoSettings.fromJson(
          jsonDecode(value) as Map<String, dynamic>,
        );
      } catch (_) {
        return const ExternalInfoSettings();
      }
    }
    return const ExternalInfoSettings();
  }

  static const _key = 'externalInfoSettings';

  Future<void> _save() async {
    await ref
        .read(sharedPreferencesProvider)
        .setString(_key, jsonEncode(state.toJson()));
  }

  Future<void> update(
    ExternalInfoSettings Function(ExternalInfoSettings settings) update,
  ) async {
    state = update(state);
    await _save();
  }
}
