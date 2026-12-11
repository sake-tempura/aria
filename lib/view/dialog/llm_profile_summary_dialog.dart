import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../i18n/strings.g.dart';

typedef LlmProfileSummaryOptions = ({int notesLimit, bool includeFollowers});

class const LlmProfileSummaryDialog({super.key}) extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = useTextEditingController(text: '15');
    final includeFollowers = useState(false);
    return AlertDialog(
      title: Text(t.aria.llmProfileSummary),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              final current = int.tryParse(controller.text.trim());
              final valid = current != null && current >= 1 && current <= 1000;
              return TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: t.aria.llmProfileNotesLimit,
                  errorText: valid ? null : t.aria.llmProfileNotesLimitInvalid,
                ),
              );
            },
          ),
          CheckboxListTile(
            value: includeFollowers.value,
            onChanged: (value) => includeFollowers.value = value ?? false,
            title: Text(t.aria.llmProfileIncludeFollowers),
            subtitle: Text(t.aria.llmProfileIncludeFollowersDescription),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.misskey.cancel),
        ),
        ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final current = int.tryParse(controller.text.trim());
            final enabled = current != null && current >= 1 && current <= 1000;
            return FilledButton(
              onPressed: enabled
                  ? () => Navigator.of(context).pop((
                      notesLimit: current,
                      includeFollowers: includeFollowers.value,
                    ))
                  : null,
              child: Text(t.misskey.ok),
            );
          },
        ),
      ],
    );
  }
}

Future<LlmProfileSummaryOptions?> showLlmProfileSummaryDialog(
  BuildContext context,
) {
  return showDialog<LlmProfileSummaryOptions>(
    context: context,
    builder: (context) => const LlmProfileSummaryDialog(),
  );
}
