import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'general_settings_notifier_provider.dart';

part 'viewed_renote_recorder_provider.g.dart';

@riverpod
Future<void> Function(String noteId) viewedRenoteRecorder(Ref ref) {
  final notifier = ref.read(generalSettingsNotifierProvider.notifier);
  return notifier.addViewedRenote;
}
