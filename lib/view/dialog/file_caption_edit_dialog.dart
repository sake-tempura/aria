import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart' hide Clip;

import '../../constant/shortcuts.dart';
import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../model/post_file.dart';
import '../../model/tempura/llm_settings.dart';
import '../../provider/llm/llm_service_provider.dart';
import '../../provider/llm/llm_settings_notifier_provider.dart';
import '../../provider/tempura_capabilities_provider.dart';
import '../../util/future_with_dialog.dart';
import '../../util/llm.dart';
import '../widget/post_file_thumbnail.dart';
import 'audio_dialog.dart';
import 'image_dialog.dart';
import 'image_gallery_dialog.dart';
import 'video_dialog.dart';

class const FileCaptionEditDialog({
  super.key,
  required final Account account,
  required final PostFile file,
}) extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = useTextEditingController(text: file.comment);
    final capabilities = ref.watch(tempuraCapabilitiesProvider(account)).value;
    final llmSettings = ref.watch(tempuraLlmSettingsNotifierProvider(account));
    final canGenerateAltText =
        file is DrivePostFile &&
        (file.type?.startsWith('image/') ?? false) &&
        !(file.type?.toLowerCase().contains('gif') ?? false) &&
        canUseLlmMode(llmSettings.mode, capabilities);
    final aspectRatio = switch (file) {
      DrivePostFile(
        file: DriveFile(
          properties: DriveFileProperties(:final width?, :final height?),
        ),
      ) =>
        width / height,
      _ => 16 / 9,
    };
    final theme = Theme.of(context);

    return AlertDialog(
      title: Text(t.misskey.describeFile),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: double.maxFinite,
              minHeight: 90.0,
              maxHeight: 360.0,
            ),
            child: AspectRatio(
              aspectRatio: aspectRatio,
              child: Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: switch (file.type) {
                    final type? when type.startsWith('image/') =>
                      () => switch (file) {
                        LocalPostFile(:final file) => showImageDialog(
                          context,
                          file: file,
                        ),
                        DrivePostFile(:final file) => showImageGalleryDialog(
                          context,
                          files: [file],
                        ),
                      },
                    final type? when type.startsWith('video/') =>
                      () => showDialog<void>(
                        context: context,
                        builder: (context) => VideoDialog(
                          url: switch (file) {
                            DrivePostFile(:final file) => file.url,
                            _ => null,
                          },
                          file: switch (file) {
                            LocalPostFile(:final file) => file,
                            _ => null,
                          },
                          fileName: file.name,
                          thumbnailUrl: switch (file) {
                            DrivePostFile(:final file) => file.thumbnailUrl,
                            _ => null,
                          },
                        ),
                      ),
                    final type? when type.startsWith('audio/') =>
                      () => showDialog<void>(
                        context: context,
                        builder: (context) => AudioDialog(
                          account: account,
                          url: switch (file) {
                            DrivePostFile(:final file) => file.url,
                            _ => null,
                          },
                          file: switch (file) {
                            LocalPostFile(:final file) => file,
                            _ => null,
                          },
                          fileName: file.name,
                          user: switch (file) {
                            DrivePostFile(:final file) => file.user,
                            _ => null,
                          },
                        ),
                      ),
                    _ => null,
                  },
                  child: PostFileThumbnail(
                    height: 360.0,
                    file: file,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16.0),
          Shortcuts(
            shortcuts: {
              ...disablingTextShortcuts,
              submitActivator: VoidCallbackIntent(
                () => context.pop(controller.text),
              ),
            },
            child: TextField(
              controller: controller,
              decoration: InputDecoration(
                labelText: t.misskey.caption,
                enabledBorder: theme.inputDecorationTheme.border,
                alignLabelWithHint: true,
              ),
              onSubmitted: (value) => context.pop(value),
              maxLines: 5,
              autofocus: true,
              onTapOutside: (_) => primaryFocus?.unfocus(),
            ),
          ),
        ],
      ),
      actions: [
        if (canGenerateAltText)
          ElevatedButton.icon(
            onPressed: () async {
              final confirmed = await confirmLlmUse(
                context: context,
                visibility: NoteVisibility.specified,
              );
              if (!context.mounted || !confirmed) return;
              final driveFile = (file as DrivePostFile).file;
              final result = await futureWithCancelableDialog(
                context,
                (cancelToken) => ref
                    .read(tempuraLlmServiceProvider(account))
                    .generate(
                      text: 'Generate concise alt text for this image. Describe visible content objectively and do not identify people.',
                      prompt: 'Return only alt text suitable for a Misskey image caption, without a leading "ALT" label.',
                      purpose: 'other',
                      fileUris: [driveFile.url],
                      cancelToken: cancelToken,
                    ),
              );
              if (result != null && result.trim().isNotEmpty) {
                controller.text = result.trim();
              }
            },
            icon: const Icon(Icons.smart_toy),
            label: Text(t.aria.generateAltText),
          ),
        ElevatedButton(
          onPressed: () => context.pop(controller.text),
          child: Text(t.misskey.ok),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            foregroundColor: theme.colorScheme.primary,
            backgroundColor: theme.colorScheme.surfaceContainerLowest,
          ),
          onPressed: () => context.pop(),
          child: Text(t.misskey.cancel),
        ),
      ],
      scrollable: true,
    );
  }
}
