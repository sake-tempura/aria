import 'package:misskey_dart/misskey_dart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../model/account.dart';
import '../model/tempura_capabilities.dart';
import '../util/role_permissions.dart';
import 'api/endpoints_notifier_provider.dart';
import 'api/i_notifier_provider.dart';
import 'api/meta_notifier_provider.dart';
import 'api/misskey_provider.dart';

part 'tempura_capabilities_provider.g.dart';

@riverpod
FutureOr<TempuraCapabilities> tempuraCapabilities(
  Ref ref,
  Account account,
) async {
  List<String> endpoints;
  try {
    endpoints = await ref.watch(endpointsNotifierProvider(account.host).future);
  } catch (_) {
    return TempuraCapabilities.unsupported;
  }

  MetaResponse? meta;
  try {
    meta = await ref.watch(metaNotifierProvider(account.host).future);
  } catch (_) {}
  MeDetailed? i;
  if (!account.isGuest) {
    try {
      i = await ref.watch(iNotifierProvider(account).future);
    } catch (_) {}
  }
  bool hasEndpoint(String endpoint) => endpoints.contains(endpoint);

  var supportsDeliveryTargets = false;
  var supportsScheduledDelete = false;
  var supportsAntennaTimelineSearch = false;
  var supportsListenbrainzProfile = false;
  if (hasEndpoint('notes/create')) {
    try {
      final endpoint = await ref
          .read(misskeyProvider(account))
          .endpoint(const EndpointRequest(endpoint: 'notes/create'));
      final params = endpoint.params.map((param) => param.name).toSet();
      supportsDeliveryTargets =
          params.contains('deliveryTargets') &&
          hasEndpoint('i/followers-servers');
      supportsScheduledDelete = params.contains('scheduledDelete');
    } catch (_) {}
  }
  if (hasEndpoint('i/update')) {
    try {
      final endpoint = await ref
          .read(misskeyProvider(account))
          .endpoint(const EndpointRequest(endpoint: 'i/update'));
      supportsListenbrainzProfile = endpoint.params
          .map((param) => param.name)
          .contains('listenbrainz');
    } catch (_) {}
  }
  if (hasEndpoint('antennas/notes')) {
    try {
      final endpoint = await ref
          .read(misskeyProvider(account))
          .endpoint(const EndpointRequest(endpoint: 'antennas/notes'));
      supportsAntennaTimelineSearch = endpoint.params
          .map((param) => param.name)
          .contains('query');
    } catch (_) {}
  }

  final llmEndpoint = hasEndpoint('notes/llm-gen');
  final canUseLlmPolicy = canUseAdministratorBypassedRolePolicy(
    i,
    i?.policies?.canUseGeminiLLMAPI,
  );
  final serverOpenAIEnabled = meta?.serverOpenAIEnabled ?? false;
  final destinationId = meta?.serverOpenAIDestinationId;

  return TempuraCapabilities(
    customTimeline: hasEndpoint('notes/custom-timeline'),
    llmEndpoint: llmEndpoint,
    serverLlm:
        llmEndpoint &&
        canUseLlmPolicy &&
        serverOpenAIEnabled &&
        destinationId != null,
    relayedUserLlm: llmEndpoint && canUseLlmPolicy,
    directUserLlm: true,
    publicNonLtlNote: i?.policies?.canPublicNonLtlNote ?? false,
    makePrivate: hasEndpoint('notes/make-private'),
    quoteMute: hasEndpoint('quote-mute/create'),
    avatarDecorationMuting: hasEndpoint('avatar-decoration-muting/create'),
    followHistory: hasEndpoint('following/history'),
    followRequestHistory: hasEndpoint('following/requests/history'),
    relays: hasEndpoint('relays/list'),
    multipartUpload: hasEndpoint('drive/files/create-multipart-upload'),
    quotes: hasEndpoint('notes/quotes'),
    deliveryTargets: supportsDeliveryTargets,
    scheduledDelete: supportsScheduledDelete,
    reactionStats: hasEndpoint('reaction-stats'),
    contactForm:
        hasEndpoint('contact-form/submit') &&
        (meta?.enableContactForm ?? false),
    inviteCheck: hasEndpoint('invite/check'),
    avatarDecorationSearch: hasEndpoint('search-avatar-decorations'),
    antennaExtensions: hasEndpoint('antennas/match-info'),
    antennaTimelineSearch: supportsAntennaTimelineSearch,
    antennaRemoveNote: hasEndpoint('antennas/remove-note'),
    serverOpenAIDestinationId: destinationId,
    listenbrainzProfile: supportsListenbrainzProfile,
  );
}
