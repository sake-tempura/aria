import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../constant/max_content_width.dart';
import '../../../i18n/strings.g.dart';
import '../../../model/account.dart';
import '../../../provider/api/endpoints_notifier_provider.dart';
import '../../../provider/api/i_notifier_provider.dart';
import '../../../provider/api/meta_notifier_provider.dart';
import '../../../provider/tempura_capabilities_provider.dart';
import '../../../util/role_permissions.dart';
import '../../widget/account_settings_scaffold.dart';
import '../../widget/haptic_feedback_refresh_indicator.dart';

class const TempuraSettingsPage({super.key, required final Account account})
    extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final capabilitiesAsync = ref.watch(tempuraCapabilitiesProvider(account));
    final endpoints =
        ref.watch(endpointsNotifierProvider(account.host)).value ?? const [];
    final i = ref.watch(iNotifierProvider(account)).value;
    final meta = ref.watch(metaNotifierProvider(account.host)).value;
    final theme = Theme.of(context);

    bool hasEndpoint(String endpoint) => endpoints.contains(endpoint);

    String availabilitySubtitle({
      required bool serverAvailable,
      bool roleAvailable = true,
    }) {
      if (!serverAvailable) return t.aria.tempuraFeatureUnavailableOnServer;
      if (!roleAvailable) return t.aria.tempuraFeatureUnavailableForRole;
      return t.aria.tempuraFeatureAvailable;
    }

    Widget sectionLabel(String label) {
      return Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 8.0),
          width: maxContentWidth,
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      );
    }

    Widget featureTile({
      required IconData icon,
      required String title,
      required bool serverAvailable,
      bool roleAvailable = true,
      String? location,
    }) {
      final available = serverAvailable && roleAvailable;
      return Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 8.0),
          width: maxContentWidth,
          child: ListTile(
            leading: Icon(icon),
            title: Text(title),
            subtitle: Text(
              availabilitySubtitle(
                serverAvailable: serverAvailable,
                roleAvailable: roleAvailable,
              ),
            ),
            trailing: Icon(
              available ? Icons.check_circle : Icons.block,
              color: available
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurface.withValues(alpha: 0.45),
            ),
            onTap: location == null ? null : () => context.push(location),
          ),
        ),
      );
    }

    final accountPath = '/settings/accounts/$account';
    final capabilities = capabilitiesAsync.value;
    final canUseLlm = canUseAdministratorBypassedRolePolicy(
      i,
      i?.policies?.canUseGeminiLLMAPI,
    );
    final canReadFollowHistory = canUseAdministratorBypassedRolePolicy(
      i,
      i?.policies?.canReadFollowHistory,
    );

    return AccountSettingsScaffold(
      account: account,
      appBar: AppBar(title: Text(t.aria.tempuraSettings)),
      selectedDestination: AccountSettingsDestination.tempura,
      body: HapticFeedbackRefreshIndicator(
        onRefresh: () async {
          ref.invalidate(tempuraCapabilitiesProvider(account));
          ref.invalidate(endpointsNotifierProvider(account.host));
          ref.invalidate(metaNotifierProvider(account.host));
          if (!account.isGuest) {
            ref.invalidate(iNotifierProvider(account));
          }
        },
        child: ListTileTheme(
          data: ListTileThemeData(tileColor: theme.colorScheme.surface),
          child: ListView(
            children: [
              const SizedBox(height: 16.0),
              Center(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8.0),
                  width: maxContentWidth,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.aria.tempuraSettings,
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8.0),
                          Text(t.aria.tempuraSettingsDescription),
                          if (capabilities != null &&
                              !capabilities.isTempuraServer) ...[
                            const SizedBox(height: 8.0),
                            Text(
                              t.aria.tempuraServerNotDetected,
                              style: TextStyle(
                                color: theme.colorScheme.onSurface.withValues(
                                  alpha: 0.7,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16.0),
              sectionLabel(t.aria.tempuraFeatureAvailability),
              const SizedBox(height: 8.0),
              featureTile(
                icon: Icons.view_timeline,
                title: t.aria.customTimeline,
                serverAvailable: hasEndpoint('notes/custom-timeline'),
                location: '/settings/tab',
              ),
              featureTile(
                icon: Icons.smart_toy,
                title: t.aria.llmSettings,
                serverAvailable: hasEndpoint('notes/llm-gen'),
                roleAvailable: canUseLlm,
                location: '$accountPath/llm',
              ),
              featureTile(
                icon: Icons.auto_awesome,
                title: t.aria.tlDigest,
                serverAvailable: true,
                location: '/tl-digest/$account',
              ),
              featureTile(
                icon: Icons.visibility_off,
                title: t.aria.publicNonLtl,
                serverAvailable: capabilities?.isTempuraServer ?? false,
                roleAvailable: i?.policies?.canPublicNonLtlNote ?? false,
              ),
              featureTile(
                icon: Icons.lock_reset,
                title: t.aria.tempuraPrivacyControls,
                serverAvailable:
                    hasEndpoint('notes/make-private') ||
                    hasEndpoint('notes/make-private-many'),
                location: '$accountPath/privacy',
              ),
              featureTile(
                icon: Icons.history,
                title: t.aria.followHistory,
                serverAvailable: hasEndpoint('following/history'),
                roleAvailable: canReadFollowHistory,
                location: '$accountPath/privacy/follow-history',
              ),
              featureTile(
                icon: Icons.cleaning_services,
                title: t.aria.accountTruncate,
                serverAvailable: hasEndpoint('i/truncate-account'),
                roleAvailable: canUseAdministratorBypassedRolePolicy(
                  i,
                  i?.policies?.canUseTruncate,
                ),
                location: '$accountPath/privacy',
              ),
              featureTile(
                icon: Icons.format_quote,
                title: t.aria.tempuraMutes,
                serverAvailable:
                    hasEndpoint('quote-mute/create') ||
                    hasEndpoint('avatar-decoration-muting/create'),
                location: '$accountPath/mute-block/tempura-mutes',
              ),
              featureTile(
                icon: Icons.cloud_upload,
                title: t.aria.multipartUpload,
                serverAvailable: hasEndpoint(
                  'drive/files/create-multipart-upload',
                ),
                location: '$accountPath/drive',
              ),
              featureTile(
                icon: Icons.schedule,
                title: t.aria.scheduledDelete,
                serverAvailable: capabilities?.scheduledDelete ?? false,
              ),
              featureTile(
                icon: Icons.public,
                title: t.aria.deliveryTargets,
                serverAvailable: capabilities?.deliveryTargets ?? false,
              ),
              featureTile(
                icon: Icons.contact_mail,
                title: t.aria.contactForm,
                serverAvailable:
                    hasEndpoint('contact-form/submit') &&
                    (meta?.enableContactForm ?? false),
                location: '/$account/servers/${account.host}',
              ),
              featureTile(
                icon: Icons.query_stats,
                title: t.aria.reactionStats,
                serverAvailable: hasEndpoint('reaction-stats'),
                location: '/$account/reaction-stats',
              ),
              featureTile(
                icon: Icons.auto_awesome,
                title: t.aria.avatarDecorationSearch,
                serverAvailable: hasEndpoint('search-avatar-decorations'),
                location: '$accountPath/profile',
              ),
              featureTile(
                icon: Icons.music_note,
                title: t.aria.listenbrainzProfile,
                serverAvailable: capabilities?.listenbrainzProfile ?? false,
                location: '$accountPath/profile',
              ),
              const SizedBox(height: 16.0),
              sectionLabel(t.aria.tempuraQuickSettings),
              const SizedBox(height: 8.0),
              Center(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8.0),
                  width: maxContentWidth,
                  child: ListTile(
                    leading: const Icon(Icons.adjust),
                    title: Text(t.aria.serverRecommendedPreferences),
                    trailing: const Icon(Icons.navigate_next),
                    onTap: () =>
                        context.push('$accountPath/recommended-preferences'),
                  ),
                ),
              ),
              Center(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8.0),
                  width: maxContentWidth,
                  child: ListTile(
                    leading: const Icon(Icons.menu_book),
                    title: Text(t.aria.tempuraFeatureCatalog),
                    subtitle: Text(t.aria.tempuraFeatureCatalogDescription),
                    trailing: const Icon(Icons.navigate_next),
                    onTap: () => context.push('/tempura-diff'),
                  ),
                ),
              ),
              const SizedBox(height: 32.0),
            ],
          ),
        ),
      ),
    );
  }
}
