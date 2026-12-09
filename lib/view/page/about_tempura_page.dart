import 'package:dio/dio.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../constant/max_content_width.dart';
import '../../gen/assets.gen.dart';
import '../../i18n/strings.g.dart';
import '../../provider/accounts_notifier_provider.dart';
import '../../provider/dio_provider.dart';
import '../../provider/misskey_colors_provider.dart';
import '../../provider/proxied_image_url_provider.dart';
import '../../util/launch_url.dart';
import '../widget/image_widget.dart';

const _contributors = [
  (github: 'lqvp', name: 'lqvp'),
  (github: 'r-ca', name: 'ろむねこ'),
  (github: 'chan-mai', name: 'mq1'),
  (github: 'Steve-0628', name: 'すてさん'),
  (github: 'r2iz', name: 'r2iz'),
  (github: 'tai-cha', name: 'taichan'),
  (github: 'sim1222', name: 'こけっち'),
  (github: 'harumaki2000', name: 'harumaki2000'),
];

const _officialServers = [
  (
    name: 'Tempura Official',
    url: 'https://misskey.vip',
    description: 'lqvpが運営する公式サーバー',
    isOfficial: true,
  ),
  (
    name: 'Tempura Develop',
    url: 'https://mi-tempura.n8.lc',
    description: 'lqvpが運営する開発用サーバー',
    isOfficial: true,
  ),
];

const _partnerServers = [
  (
    name: 'しゃふすきー',
    url: 'https://shahu.ski',
    description: 'tempuraを利用した信頼できるサーバー',
    isOfficial: false,
  ),
  (
    name: 'もじもじデート',
    url: 'https://mojimoji.date',
    description: 'tempuraを利用した信頼できるサーバー2',
    isOfficial: false,
  ),
  (
    name: 'よるすきー',
    url: 'https://misskey.blue',
    description: 'tempuraを利用した信頼できるサーバー3',
    isOfficial: false,
  ),
];

class const AboutTempuraPage({super.key}) extends ConsumerWidget {
  Widget _buildSectionLabel(BuildContext context, String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 4.0),
      child: Text(label, style: Theme.of(context).textTheme.titleSmall),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = ref.watch(
      misskeyColorsProvider(Theme.of(context).brightness),
    );

    return Scaffold(
      appBar: AppBar(title: Text(t.aria.aboutTempura)),
      body: ListView(
        children: [
          Center(
            child: Container(
              margin: const EdgeInsets.all(8.0),
              width: maxContentWidth,
              child: Card.filled(
                color: colors.panel,
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      SvgPicture.asset(
                        Assets.misskey.packages.frontend.assets.logoTempura,
                        width: 260.0,
                      ),
                      const SizedBox(height: 8.0),
                      Text(
                        t.aria.tempuraDescription,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 8.0),
              width: maxContentWidth,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.auto_awesome),
                    title: Text(t.aria.tempuraFeatureCatalog),
                    onTap: () => context.push('/tempura-diff'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.history),
                    title: Text(t.aria.tempuraReleases),
                    subtitle: const Text('GitHub'),
                    onTap: () => launchUrl(
                      ref,
                      Uri.https('github.com', 'lqvp/misskey-tempura/releases'),
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.code),
                    title: Text(t.aria.tempuraSourceCode),
                    subtitle: const Text('GitHub'),
                    onTap: () => launchUrl(
                      ref,
                      Uri.https('github.com', 'lqvp/misskey-tempura'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Center(
            child: Container(
              width: maxContentWidth,
              margin: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionLabel(context, t.aria.tempuraContributors),
                  Card.filled(
                    color: colors.panel,
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Wrap(
                        spacing: 8.0,
                        runSpacing: 8.0,
                        children: [
                          for (final contributor in _contributors)
                            InputChip(
                              avatar: ClipOval(
                                child: ImageWidget(
                                  url:
                                      'https://github.com/${contributor.github}.png',
                                  width: 24.0,
                                  height: 24.0,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              label: Text(contributor.name),
                              onPressed: () => launchUrl(
                                ref,
                                Uri.https('github.com', contributor.github),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  _buildSectionLabel(context, t.aria.tempuraOfficialServers),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Text(
                      t.aria.tempuraOfficialServersDescription,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  for (final server in _officialServers)
                    _TempuraServerTile(server: server),
                  _buildSectionLabel(context, t.aria.tempuraPartnerServers),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Text(
                      t.aria.tempuraPartnerServersDescription,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  for (final server in _partnerServers)
                    _TempuraServerTile(server: server),
                  const SizedBox(height: 16.0),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<Uri> _resolveTempuraServerIcon(WidgetRef ref, String serverUrl) async {
  final baseUri = Uri.parse(serverUrl);
  final fallback = baseUri.resolve('/favicon.ico');
  try {
    final response = await ref
        .read(dioProvider)
        .postUri<Map<String, dynamic>>(
          baseUri.resolve('/api/meta'),
          data: {'detail': false},
          options: Options(receiveTimeout: const Duration(seconds: 5)),
        );
    final data = response.data;
    final iconUrl = data?['iconUrl'] ?? data?['faviconUrl'];
    if (iconUrl is String && iconUrl.isNotEmpty) {
      final parsed = Uri.tryParse(iconUrl);
      if (parsed != null) {
        return baseUri.resolveUri(parsed);
      }
    }
  } catch (_) {}
  return fallback;
}

class const _TempuraServerTile({
  required final ({
    String name,
    String url,
    String description,
    bool isOfficial,
  })
  server,
}) extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uri = Uri.parse(server.url);
    final iconUrl =
        useFuture(
          useMemoized(() => _resolveTempuraServerIcon(ref, server.url), [
            server.url,
          ]),
        ).data ??
        uri.resolve('/favicon.ico');
    final accountHost = ref.watch(
      accountsNotifierProvider.select(
        (accounts) => accounts.isEmpty ? null : accounts.first.host,
      ),
    );
    final displayIconUrl = accountHost != null && accountHost.isNotEmpty
        ? ref.watch(
                proxiedImageUrlProvider(accountHost, iconUrl, preview: true),
              ) ??
              iconUrl
        : iconUrl;
    return ListTile(
      leading: ClipOval(
        child: ImageWidget(
          url: displayIconUrl.toString(),
          width: 36.0,
          height: 36.0,
          fit: BoxFit.cover,
          errorBuilder: (context, _, _) => const Icon(Icons.dns),
        ),
      ),
      title: Row(
        children: [
          Flexible(child: Text(server.name)),
          if (server.isOfficial) ...[
            const SizedBox(width: 8.0),
            Badge(label: Text(t.aria.tempuraOfficialBadge)),
          ] else ...[
            const SizedBox(width: 8.0),
            Badge(
              backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
              textColor: Theme.of(context).colorScheme.onSecondaryContainer,
              label: Text(t.aria.tempuraPartnerBadge),
            ),
          ],
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [Text(server.description), Text(uri.host)],
      ),
      onTap: () => launchUrl(ref, uri),
    );
  }
}
