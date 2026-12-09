import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../util/notification_digest.dart';

class NotificationDigestDialog extends StatelessWidget {
  const new({super.key, required this.account, required this.digest});

  final Account account;
  final ParsedNotificationDigest digest;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(t.aria.llmNotificationDigest),
      content: SizedBox(
        width: 560.0,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (digest.topics.isNotEmpty)
                for (final (index, topic) in digest.topics.indexed) ...[
                  if (index > 0) const Divider(height: 24.0),
                  Text(topic.title, style: theme.textTheme.titleMedium),
                  if (topic.summary.isNotEmpty) ...[
                    const SizedBox(height: 6.0),
                    SelectableText(topic.summary),
                  ],
                  if (topic.refs.isNotEmpty) ...[
                    const SizedBox(height: 8.0),
                    Wrap(
                      spacing: 6.0,
                      runSpacing: 6.0,
                      children: [
                        for (final ref in topic.refs)
                          ActionChip(
                            label: Text(ref.username),
                            onPressed: () {
                              final router = GoRouter.of(context);
                              Navigator.of(context).pop();
                              router.push('/$account/notes/${ref.noteId}');
                            },
                          ),
                      ],
                    ),
                  ],
                ],
              if (digest.fallbackText case final fallbackText?) ...[
                if (digest.topics.isNotEmpty) const Divider(height: 24.0),
                SelectableText(fallbackText),
              ] else if (digest.topics.isEmpty)
                Text(t.aria.llmNotificationDigestEmpty),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.misskey.close),
        ),
      ],
    );
  }
}
