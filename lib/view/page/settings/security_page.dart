import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../../constant/max_content_width.dart';
import '../../../i18n/strings.g.dart';
import '../../../model/account.dart';
import '../../../provider/api/login_risk_footprints_notifier_provider.dart';
import '../../widget/account_settings_scaffold.dart';
import '../../widget/error_message.dart';
import '../../widget/paginated_list_view.dart';
import '../../widget/time_widget.dart';

class const SecurityPage({super.key, required final Account account})
    extends ConsumerWidget {
  String _challengeLabel(SigninChallenge? challenge) {
    return switch (challenge) {
      SigninChallenge.emailCode => t.aria.loginRiskChallengeEmailCode,
      SigninChallenge.passed => t.aria.loginRiskChallengePassed,
      SigninChallenge.failed => t.aria.loginRiskChallengeFailed,
      null => t.misskey.unknown,
    };
  }

  String _reasonLabel(String reason) {
    return switch (reason) {
      'newDevice' => t.aria.loginRiskReasonNewDevice,
      'newCountry' => t.aria.loginRiskReasonNewCountry,
      'newAsn' => t.aria.loginRiskReasonNewAsn,
      'newPrefix' => t.aria.loginRiskReasonNewPrefix,
      'recentOtherCountry' => t.aria.loginRiskReasonRecentOtherCountry,
      'tor' => t.aria.loginRiskReasonTor,
      'spamhausDrop' => t.aria.loginRiskReasonSpamhausDrop,
      'datacenter' => t.aria.loginRiskReasonDatacenter,
      'vpn' => t.aria.loginRiskReasonVpn,
      'accountFailures' => t.aria.loginRiskReasonAccountFailures,
      'ipSpray' => t.aria.loginRiskReasonIpSpray,
      'dormant' => t.aria.loginRiskReasonDormant,
      'learning' => t.aria.loginRiskReasonLearning,
      'untrustedIp' => t.aria.loginRiskReasonUntrustedIp,
      _ => reason,
    };
  }

  Widget _signinTile(BuildContext context, Signin signin) {
    final theme = Theme.of(context);
    final chips = [
      if (signin.country case final country?) Chip(label: Text(country)),
      if (signin.asn case final asn?) Chip(label: Text('AS$asn')),
      if (signin.riskScore case final riskScore?)
        Chip(label: Text('${t.aria.loginRiskScore}: $riskScore')),
      if (signin.challenge case final challenge?)
        Chip(label: Text(_challengeLabel(challenge))),
    ];

    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                signin.success ? Icons.check_circle : Icons.cancel,
                color: signin.success
                    ? theme.colorScheme.primary
                    : theme.colorScheme.error,
                size: 20.0,
              ),
              const SizedBox(width: 8.0),
              Expanded(
                child: Text(
                  signin.ip,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontFamily: 'monospace',
                  ),
                ),
              ),
              TimeWidget(time: signin.createdAt),
            ],
          ),
          if (chips.isNotEmpty) ...[
            const SizedBox(height: 8.0),
            Wrap(spacing: 4.0, runSpacing: 4.0, children: chips),
          ],
          if (signin.riskReasons case final reasons?
              when reasons.isNotEmpty) ...[
            const SizedBox(height: 8.0),
            Text(
              t.aria.loginRiskReasons,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4.0),
            Wrap(
              spacing: 4.0,
              runSpacing: 4.0,
              children: [
                for (final reason in reasons)
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(_reasonLabel(reason)),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final available = ref.watch(loginRiskFootprintsAvailableProvider(account));

    return AccountSettingsScaffold(
      account: account,
      selectedDestination: AccountSettingsDestination.security,
      appBar: AppBar(title: Text(t.misskey.security)),
      body: switch (available) {
        AsyncData(:final value) when !value => ListView(
          padding: const EdgeInsets.all(24.0),
          children: [
            Center(
              child: Container(
                width: maxContentWidth,
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  t.aria.loginRiskFootprintsUnavailable,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
        AsyncData() => PaginatedListView(
          paginationState: ref.watch(
            loginRiskFootprintsNotifierProvider(account),
          ),
          noItemsLabel: t.aria.loginRiskFootprintsEmpty,
          header: SliverToBoxAdapter(
            child: Center(
              child: Container(
                margin: const EdgeInsets.all(8.0),
                width: maxContentWidth,
                padding: const EdgeInsets.symmetric(
                  horizontal: 8.0,
                  vertical: 4.0,
                ),
                child: Text(t.aria.loginRiskFootprintsDescription),
              ),
            ),
          ),
          itemBuilder: _signinTile,
          onRefresh: () =>
              ref.refresh(loginRiskFootprintsNotifierProvider(account).future),
          loadMore: (skipError) => ref
              .read(loginRiskFootprintsNotifierProvider(account).notifier)
              .loadMore(skipError: skipError),
        ),
        AsyncError(:final error, :final stackTrace) => Center(
          child: Container(
            width: maxContentWidth,
            margin: const EdgeInsets.all(16.0),
            child: ErrorMessage(error: error, stackTrace: stackTrace),
          ),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}
