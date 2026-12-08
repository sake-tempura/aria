import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../constant/max_content_width.dart';
import '../../../i18n/strings.g.dart';
import '../../../model/account.dart';
import '../../../provider/api/meta_notifier_provider.dart';
import '../../../provider/server_recommended_preferences_provider.dart';
import '../../widget/account_settings_scaffold.dart';
import '../../widget/haptic_feedback_refresh_indicator.dart';
import '../../widget/server_recommended_preferences_editor.dart';

class const ServerRecommendedPreferencesPage({
  super.key,
  required final Account account,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recommendations = ref.watch(
      serverRecommendedPreferencesProvider(account),
    );

    return AccountSettingsScaffold(
      account: account,
      selectedDestination: AccountSettingsDestination.recommendedPreferences,
      appBar: AppBar(title: Text(t.aria.serverRecommendedPreferences)),
      body: HapticFeedbackRefreshIndicator(
        onRefresh: () => ref.refresh(metaNotifierProvider(account.host).future),
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          children: [
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: switch (recommendations) {
                      null => Text(t.aria.serverRecommendedPreferencesNoItems),
                      final recommendations
                          when recommendations.differingEntries.isEmpty =>
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.aria.serverRecommendedPreferencesDescription,
                            ),
                            const SizedBox(height: 16.0),
                            Text(t.aria.serverRecommendedPreferencesUnchanged),
                          ],
                        ),
                      final recommendations => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t.aria.serverRecommendedPreferencesDescription),
                          const SizedBox(height: 8.0),
                          ServerRecommendedPreferencesEditor(
                            account: account,
                            entries: recommendations.entries,
                          ),
                        ],
                      ),
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
