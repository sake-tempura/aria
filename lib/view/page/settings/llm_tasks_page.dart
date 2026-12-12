import 'dart:convert';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../../i18n/strings.g.dart';
import '../../../model/account.dart';
import '../../../model/tempura/llm_task.dart';
import '../../../provider/api/misskey_provider.dart';
import '../../../provider/llm/llm_server_jobs_provider.dart';
import '../../../provider/llm/llm_tasks_notifier_provider.dart';
import '../../../util/future_with_dialog.dart';

class const LlmTasksPage({super.key, required final Account account})
    extends ConsumerWidget {
  String _serverJobText(NotesLlmJob job) {
    final result = job.result;
    if (result == null) return job.errorMessage ?? job.errorCode ?? '';
    final choices = result['choices'];
    if (choices is List && choices.isNotEmpty) {
      final first = choices.first;
      if (first is Map) {
        final message = first['message'];
        if (message is Map && message['content'] is String) {
          return message['content'] as String;
        }
      }
    }
    return const JsonEncoder.withIndent('  ').convert(result);
  }

  IconData _serverStatusIcon(NotesLlmJob job) {
    return switch (job.status) {
      NotesLlmJobStatus.succeeded => Icons.check_circle,
      NotesLlmJobStatus.failed => Icons.error,
      NotesLlmJobStatus.canceled => Icons.cancel,
      NotesLlmJobStatus.expired => Icons.schedule,
      NotesLlmJobStatus.queued ||
      NotesLlmJobStatus.running ||
      null => Icons.hourglass_top,
    };
  }

  IconData _localStatusIcon(TempuraLlmTask task) {
    return switch (task.status) {
      TempuraLlmTaskStatus.running => Icons.hourglass_top,
      TempuraLlmTaskStatus.succeeded => Icons.check_circle,
      TempuraLlmTaskStatus.failed => Icons.error,
      TempuraLlmTaskStatus.canceled => Icons.cancel,
    };
  }

  Future<void> _showDetail(
    BuildContext context, {
    required String title,
    required String body,
  }) {
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: SelectableText(body)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(t.misskey.close),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final serverJobs = ref.watch(tempuraLlmServerJobsProvider(account));
    final localTasks = ref.watch(tempuraLlmTasksNotifierProvider(account));
    return Scaffold(
      appBar: AppBar(
        title: Text(t.aria.llmTasks),
        actions: [
          if (localTasks.isNotEmpty)
            IconButton(
              tooltip: t.misskey.clear,
              onPressed: () => ref
                  .read(tempuraLlmTasksNotifierProvider(account).notifier)
                  .clear(),
              icon: const Icon(Icons.clear_all),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () =>
            ref.refresh(tempuraLlmServerJobsProvider(account).future),
        child: ListView(
          children: [
            if (serverJobs case AsyncData(value: final jobs)
                when jobs.isNotEmpty) ...[
              ListTile(
                title: Text(
                  t.aria.llmServerTasks,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              for (final job in jobs)
                ListTile(
                  leading: Icon(_serverStatusIcon(job)),
                  title: Text(job.purpose),
                  subtitle: Text(
                    '${job.status?.name ?? 'unknown'} · ${job.createdAt.toLocal()}',
                  ),
                  trailing: switch (job.status) {
                    NotesLlmJobStatus.queued ||
                    NotesLlmJobStatus.running => IconButton(
                      tooltip: t.misskey.cancel,
                      icon: const Icon(Icons.cancel_outlined),
                      onPressed: () async {
                        await futureWithDialog(
                          context,
                          ref
                              .read(misskeyProvider(account))
                              .notes
                              .llmJobsCancel(
                                NotesLlmJobsCancelRequest(jobId: job.id),
                              ),
                        );
                        ref.invalidate(tempuraLlmServerJobsProvider(account));
                      },
                    ),
                    _ => null,
                  },
                  onTap: () => _showDetail(
                    context,
                    title: job.purpose,
                    body: _serverJobText(job),
                  ),
                ),
            ] else if (serverJobs case AsyncError()) ...[
              ListTile(
                leading: const Icon(Icons.error_outline),
                title: Text(t.aria.llmServerTasksUnavailable),
              ),
            ],
            if (localTasks.isNotEmpty) ...[
              ListTile(
                title: Text(
                  t.aria.llmLocalTasks,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              for (final task in localTasks)
                ListTile(
                  leading: Icon(_localStatusIcon(task)),
                  title: Text(task.purpose),
                  subtitle: Text(
                    '${task.status.name} · ${task.createdAt.toLocal()}',
                  ),
                  onTap: () => _showDetail(
                    context,
                    title: task.purpose,
                    body: [
                      if (task.inputPreview.isNotEmpty)
                        '${t.aria.llmTaskInput}:\n${task.inputPreview}',
                      if (task.result != null)
                        '${t.aria.llmTaskResult}:\n${task.result}',
                      if (task.error != null)
                        '${t.misskey.error}:\n${task.error}',
                    ].join('\n\n'),
                  ),
                ),
            ],
            if ((serverJobs.value?.isEmpty ?? true) && localTasks.isEmpty)
              Padding(
                padding: const EdgeInsets.all(32.0),
                child: Center(child: Text(t.aria.llmNoTasks)),
              ),
          ],
        ),
      ),
    );
  }
}
