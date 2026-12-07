import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../i18n/strings.g.dart';
import '../model/account.dart';
import '../provider/llm/llm_service_provider.dart';
import '../view/dialog/confirmation_dialog.dart';

Future<bool> confirmLlmUse({
  required BuildContext context,
  NoteVisibility? visibility,
  bool localOnly = false,
}) {
  final effectiveVisibility = visibility ?? NoteVisibility.public;
  final needsConfirmation =
      localOnly ||
      effectiveVisibility != NoteVisibility.public &&
          effectiveVisibility != NoteVisibility.publicNonLtl;
  if (!needsConfirmation) return Future.value(true);
  return confirm(
    context,
    title: Text(t.aria.llmPrivacy),
    message: t.aria.llmPrivateContentConfirm,
  );
}

Future<String?> generateWithLlm({
  required BuildContext context,
  required WidgetRef ref,
  required Account account,
  required String text,
  required String prompt,
  required String purpose,
  NoteVisibility? visibility,
  bool localOnly = false,
  List<String>? fileUris,
}) async {
  final effectiveVisibility = visibility ?? NoteVisibility.public;
  final needsConfirmation =
      localOnly ||
      effectiveVisibility != NoteVisibility.public &&
          effectiveVisibility != NoteVisibility.publicNonLtl;
  if (needsConfirmation) {
    final confirmed = await confirm(
      context,
      title: Text(t.aria.llmPrivacy),
      message: t.aria.llmPrivateContentConfirm,
    );
    if (!confirmed || !context.mounted) return null;
  }
  return await ref
      .read(tempuraLlmServiceProvider(account))
      .generate(
        text: text,
        prompt: prompt,
        purpose: purpose,
        fileUris: fileUris,
      );
}

Future<void> showLlmTextResult({
  required BuildContext context,
  required String title,
  required String result,
  String? applyLabel,
  void Function()? onApply,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(child: SelectableText(result)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.misskey.close),
        ),
        if (onApply != null)
          FilledButton(
            onPressed: () {
              onApply();
              Navigator.of(context).pop();
            },
            child: Text(applyLabel ?? t.misskey.apply),
          ),
      ],
    ),
  );
}
