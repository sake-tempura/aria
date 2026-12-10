import 'dart:math';

import 'package:collection/collection.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';
import 'package:uuid/uuid.dart';

import '../../../constant/max_content_width.dart';
import '../../../i18n/strings.g.dart';
import '../../../model/account.dart';
import '../../../model/image_compression_level.dart';
import '../../../model/watermark.dart';
import '../../../provider/account_settings_notifier_provider.dart';
import '../../../provider/api/drive_folder_provider.dart';
import '../../../provider/api/drive_stats_provider.dart';
import '../../../provider/api/i_notifier_provider.dart';
import '../../../util/compress_image.dart';
import '../../../util/future_with_dialog.dart';
import '../../../util/pretty_bytes.dart';
import '../../dialog/radio_dialog.dart';
import '../../widget/account_settings_scaffold.dart';
import '../../widget/haptic_feedback_refresh_indicator.dart';
import '../../widget/key_value_widget.dart';
import '../drive_page.dart';
import '../watermark_page.dart';

class const DriveSettingsPage({super.key, required final Account account})
    extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(accountSettingsNotifierProvider(account));
    final i = ref.watch(iNotifierProvider(account)).value;
    final stats = ref.watch(driveStatsProvider(account)).value;
    final usageRatio = stats != null
        ? stats.usage / max(max(1, stats.usage), stats.capacity).toDouble()
        : 0.0;
    final barColor = HSLColor.fromAHSL(
      1.0,
      (1 - usageRatio) * 180,
      0.7,
      0.5,
    ).toColor();
    final uploadFolder = switch (settings.uploadFolder) {
      final uploadFolder? =>
        ref.watch(driveFolderProvider(account, uploadFolder)).value,
      _ => null,
    };
    final theme = Theme.of(context);
    final watermarkAvailable = i?.policies?.watermarkAvailable ?? false;

    String watermarkPresetName(String? id) {
      if (id == null) return t.misskey.none;
      final preset = settings.watermarkPresets.firstWhereOrNull(
        (preset) => preset.id == id,
      );
      if (preset == null) return t.misskey.none;
      return preset.name.trim().isEmpty ? '(${t.misskey.noName})' : preset.name;
    }

    Future<void> editWatermarkPreset([WatermarkPreset? preset]) async {
      final result = await ref.context.push<WatermarkEditorResult>(
        '/$account/image/watermark',
        extra: WatermarkPageArgs(
          layers: preset?.layers ?? const [],
          presetEditMode: true,
          presetName: preset?.name ?? '',
        ),
      );
      if (result == null) return;
      final notifier = ref.read(
        accountSettingsNotifierProvider(account).notifier,
      );
      final presets = List<WatermarkPreset>.of(settings.watermarkPresets);
      final edited = WatermarkPreset(
        id: preset?.id ?? const Uuid().v4(),
        name: result.presetName,
        layers: result.layers,
      );
      final index = presets.indexWhere((item) => item.id == edited.id);
      if (index >= 0) {
        presets[index] = edited;
      } else {
        presets.add(edited);
      }
      await notifier.setWatermarkPresets(presets);
    }

    Future<void> selectDefaultWatermarkPreset() async {
      const noneValue = '__none__';
      final values = [
        noneValue,
        for (final preset in settings.watermarkPresets) preset.id,
      ];
      final result = await showRadioDialog<String>(
        ref.context,
        title: Text(t.misskey.defaultPreset),
        values: values,
        initialValue: settings.defaultWatermarkPresetId ?? noneValue,
        titleBuilder: (context, value) => Text(
          value == noneValue ? t.misskey.none : watermarkPresetName(value),
        ),
      );
      if (!ref.context.mounted || result == null) return;
      await ref
          .read(accountSettingsNotifierProvider(account).notifier)
          .setDefaultWatermarkPresetId(result == noneValue ? null : result);
    }

    return AccountSettingsScaffold(
      account: account,
      appBar: AppBar(title: Text(t.misskey.drive)),
      body: HapticFeedbackRefreshIndicator(
        onRefresh: () => Future.wait([
          ref.refresh(iNotifierProvider(account).future),
          ref.refresh(driveStatsProvider(account).future),
          if (settings.uploadFolder case final uploadFolder?)
            ref.refresh(driveFolderProvider(account, uploadFolder).future),
        ]),
        child: ListTileTheme(
          data: ListTileThemeData(tileColor: theme.colorScheme.surface),
          child: ListView(
            children: [
              const SizedBox(height: 8.0),
              Center(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8.0),
                  width: maxContentWidth,
                  child: ListTile(
                    title: Text(t.misskey.usageAmount),
                    subtitle: Container(
                      margin: const EdgeInsets.symmetric(vertical: 8.0),
                      height: 16.0,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [barColor, barColor, Colors.black12],
                          stops: [0.0, usageRatio, usageRatio],
                        ),
                        border: Border.all(color: Colors.white30),
                        borderRadius: BorderRadius.circular(8.0),
                      ),
                    ),
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(8.0),
                      ),
                    ),
                  ),
                ),
              ),
              Center(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8.0),
                  width: maxContentWidth,
                  child: Material(
                    color: theme.colorScheme.surface,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(8.0),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 8.0,
                        horizontal: 16.0,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: KeyValueWidget(
                              label: t.misskey.inUse,
                              text: stats != null
                                  ? prettyBytes(stats.usage)
                                  : null,
                              child: stats == null
                                  ? Text(
                                      t.misskey.loading,
                                      style: TextStyle(
                                        color: theme.colorScheme.onSurface
                                            .withValues(alpha: 0.5),
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                          Expanded(
                            child: KeyValueWidget(
                              label: t.misskey.capacity,
                              text: stats != null
                                  ? prettyBytes(stats.capacity)
                                  : t.misskey.loading,
                              child: stats == null
                                  ? Text(
                                      t.misskey.loading,
                                      style: TextStyle(
                                        color: theme.colorScheme.onSurface
                                            .withValues(alpha: 0.5),
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8.0),
              Center(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8.0),
                  width: maxContentWidth,
                  child: ListTile(
                    title: Text(t.misskey.uploadFolder),
                    subtitle:
                        settings.uploadFolder == null || uploadFolder != null
                        ? Text(uploadFolder?.name ?? '/')
                        : null,
                    trailing: const Icon(Icons.navigate_next),
                    onTap: () async {
                      final result = await showDialog<(DriveFolder?,)>(
                        context: ref.context,
                        builder: (context) =>
                            DrivePage(account: account, selectFolder: true),
                      );
                      if (result == null) return;
                      await ref
                          .read(
                            accountSettingsNotifierProvider(account).notifier,
                          )
                          .setUploadFolder(result.$1?.id);
                    },
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(8.0),
                      ),
                    ),
                  ),
                ),
              ),
              if (watermarkAvailable)
                Center(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 8.0),
                    width: maxContentWidth,
                    child: Material(
                      color: theme.colorScheme.surface,
                      child: Column(
                        children: [
                          ListTile(
                            leading: const Icon(Icons.copyright),
                            title: Text(t.misskey.watermark),
                            subtitle: Text(t.misskey.watermarkEditor_.tip),
                          ),
                          for (final preset in settings.watermarkPresets)
                            ListTile(
                              dense: true,
                              leading: const Icon(Icons.edit_outlined),
                              title: Text(
                                preset.name.trim().isEmpty
                                    ? '(${t.misskey.noName})'
                                    : preset.name,
                              ),
                              subtitle: Text(
                                t.aria.watermarkLayerCount(
                                  count: preset.layers.length,
                                ),
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline),
                                tooltip: t.misskey.delete,
                                onPressed: () async {
                                  final presets = settings.watermarkPresets
                                      .where((item) => item.id != preset.id)
                                      .toList();
                                  await ref
                                      .read(
                                        accountSettingsNotifierProvider(account)
                                            .notifier,
                                      )
                                      .setWatermarkPresets(presets);
                                },
                              ),
                              onTap: () => editWatermarkPreset(preset),
                            ),
                          ListTile(
                            dense: true,
                            leading: const Icon(Icons.add),
                            title: Text(t.misskey.add),
                            onTap: () => editWatermarkPreset(),
                          ),
                          ListTile(
                            dense: true,
                            title: Text(t.misskey.defaultPreset),
                            trailing: Text(
                              watermarkPresetName(
                                settings.defaultWatermarkPresetId,
                              ),
                            ),
                            onTap: settings.watermarkPresets.isEmpty
                                ? null
                                : selectDefaultWatermarkPreset,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              Center(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8.0),
                  width: maxContentWidth,
                  child: ListTile(
                    title: Text(
                      '${t.misskey.image}: ${t.misskey.defaultCompressionLevel}',
                    ),
                    subtitle: Text(
                      t.misskey.defaultCompressionLevel_description.replaceAll(
                        '<br>',
                        '\n',
                      ),
                    ),
                    trailing: Text(
                      imageCompressionLevelLabel(
                        settings.keepOriginalUploading
                            ? ImageCompressionLevel.none
                            : settings.defaultImageCompressionLevel,
                      ),
                    ),
                    onTap: () async {
                      final result =
                          await showRadioDialog<ImageCompressionLevel>(
                            ref.context,
                            title: Text(t.misskey.defaultCompressionLevel),
                            values: ImageCompressionLevel.values,
                            initialValue: settings.keepOriginalUploading
                                ? ImageCompressionLevel.none
                                : settings.defaultImageCompressionLevel,
                            titleBuilder: (context, value) =>
                                Text(imageCompressionLevelDetailedLabel(value)),
                          );
                      if (!ref.context.mounted) return;
                      if (result != null) {
                        await ref
                            .read(
                              accountSettingsNotifierProvider(account).notifier,
                            )
                            .setDefaultImageCompressionLevel(result);
                      }
                    },
                  ),
                ),
              ),
              Center(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8.0),
                  width: maxContentWidth,
                  child: ListTile(
                    title: Text(t.aria.defaultVideoCompressionLevel),
                    subtitle: Text(
                      t.misskey.defaultCompressionLevel_description.replaceAll(
                        '<br>',
                        '\n',
                      ),
                    ),
                    trailing: Text(
                      imageCompressionLevelLabel(
                        settings.defaultVideoCompressionLevel,
                      ),
                    ),
                    onTap: () async {
                      final result =
                          await showRadioDialog<ImageCompressionLevel>(
                            ref.context,
                            title: Text(t.misskey.defaultCompressionLevel),
                            values: ImageCompressionLevel.values,
                            initialValue: settings.defaultVideoCompressionLevel,
                            titleBuilder: (context, value) =>
                                Text(imageCompressionLevelDetailedLabel(value)),
                          );
                      if (!ref.context.mounted) return;
                      if (result != null) {
                        await ref
                            .read(
                              accountSettingsNotifierProvider(account).notifier,
                            )
                            .setDefaultVideoCompressionLevel(result);
                      }
                    },
                  ),
                ),
              ),
              Center(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8.0),
                  width: maxContentWidth,
                  child: SwitchListTile(
                    title: Text(t.misskey.keepOriginalFilename),
                    subtitle: Text(t.misskey.keepOriginalFilenameDescription),
                    value: settings.keepOriginalFilename,
                    onChanged: (value) => ref
                        .read(accountSettingsNotifierProvider(account).notifier)
                        .setKeepOriginalFilename(value),
                  ),
                ),
              ),
              Center(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8.0),
                  width: maxContentWidth,
                  child: SwitchListTile(
                    title: Text(t.misskey.alwaysMarkSensitive),
                    value: i?.alwaysMarkNsfw ?? false,
                    onChanged: i != null
                        ? (value) => futureWithDialog(
                            context,
                            ref
                                .read(iNotifierProvider(account).notifier)
                                .setAlwaysMarkSensitive(value),
                          )
                        : null,
                  ),
                ),
              ),
              Center(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8.0),
                  width: maxContentWidth,
                  child: SwitchListTile(
                    title: Text(t.misskey.enableAutoSensitive),
                    subtitle: Text(t.misskey.enableAutoSensitiveDescription),
                    value: i?.autoSensitive ?? false,
                    onChanged: i != null
                        ? (value) => futureWithDialog(
                            context,
                            ref
                                .read(iNotifierProvider(account).notifier)
                                .setAutoSensitive(value),
                          )
                        : null,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(8.0),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8.0),
            ],
          ),
        ),
      ),
      selectedDestination: AccountSettingsDestination.drive,
    );
  }
}
