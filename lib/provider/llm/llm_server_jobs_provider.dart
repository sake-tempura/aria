import 'package:misskey_dart/misskey_dart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../model/account.dart';
import '../api/endpoints_notifier_provider.dart';
import '../api/misskey_provider.dart';

part 'llm_server_jobs_provider.g.dart';

@riverpod
Future<List<NotesLlmJob>> tempuraLlmServerJobs(Ref ref, Account account) async {
  final endpoints = await ref.watch(
    endpointsNotifierProvider(account.host).future,
  );
  if (!endpoints.contains('notes/llm-jobs/list')) return const [];
  final response = await ref
      .watch(misskeyProvider(account))
      .notes
      .llmJobsList(const NotesLlmJobsListRequest(limit: 50));
  return response.jobs;
}
