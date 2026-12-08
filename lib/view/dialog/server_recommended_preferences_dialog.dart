import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../provider/account_settings_notifier_provider.dart';
import '../../provider/server_recommended_preferences_provider.dart';
import '../widget/server_recommended_preferences_editor.dart';

class const ServerRecommendedPreferencesDialog({
  super.key,
  required final Account account,
  required final ServerRecommendedPreferencesState recommendations,
}) extends ConsumerWidget {
  Future<void> _dismiss(WidgetRef ref) {
    return ref
        .read(accountSettingsNotifierProvider(account).notifier)
        .setServerRecommendedPreferencesDismissedHash(recommendations.hash);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AlertDialog(
      title: Text(t.aria.serverRecommendedPreferencesUpdateAvailableTitle),
      content: SizedBox(
        width: 600.0,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                t.aria.serverRecommendedPreferencesUpdateAvailableDescription,
              ),
              const SizedBox(height: 16.0),
              ServerRecommendedPreferencesEditor(
                account: account,
                entries: recommendations.entries,
                onApplied: () async {
                  await _dismiss(ref);
                  if (!context.mounted) return;
                  context.pop();
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => context.pop(),
          child: Text(t.misskey.later),
        ),
        TextButton(
          onPressed: () async {
            await _dismiss(ref);
            if (!context.mounted) return;
            context.pop();
          },
          child: Text(t.aria.serverRecommendedPreferencesNeverShow),
        ),
      ],
    );
  }
}
