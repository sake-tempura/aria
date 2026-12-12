import 'dart:convert';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:uuid/uuid.dart';

import '../../model/account.dart';
import '../../model/tempura/llm_task.dart';
import '../shared_preferences_provider.dart';

part 'llm_tasks_notifier_provider.g.dart';

@Riverpod(keepAlive: true)
class TempuraLlmTasksNotifier extends _$TempuraLlmTasksNotifier {
  static const _maxTasks = 30;

  @override
  List<TempuraLlmTask> build(Account account) {
    try {
      final value = ref.read(sharedPreferencesProvider).getString(_key);
      if (value == null) return const [];
      final decoded = jsonDecode(value);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(TempuraLlmTask.fromJson)
          .where((task) => task.id.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  String get _key => 'tempuraLlmTasks/$account';

  Future<void> record({
    required String purpose,
    required String mode,
    required TempuraLlmTaskStatus status,
    String inputPreview = '',
    String? result,
    String? error,
  }) async {
    final now = DateTime.now();
    final task = TempuraLlmTask(
      id: const Uuid().v4(),
      purpose: purpose,
      mode: mode,
      status: status,
      createdAt: now,
      updatedAt: now,
      inputPreview: inputPreview.length > 300
          ? inputPreview.substring(0, 300)
          : inputPreview,
      result: result,
      error: error,
    );
    state = [task, ...state].take(_maxTasks).toList();
    await _save();
  }

  Future<void> clear() async {
    state = const [];
    await ref.read(sharedPreferencesProvider).remove(_key);
  }

  Future<void> _save() async {
    await ref
        .read(sharedPreferencesProvider)
        .setString(
          _key,
          jsonEncode(state.map((task) => task.toJson()).toList()),
        );
  }
}
