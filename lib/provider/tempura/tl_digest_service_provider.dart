import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:misskey_dart/misskey_dart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../model/account.dart';
import '../../model/tempura/llm_settings.dart';
import '../../model/tempura/tl_digest_settings.dart';
import '../../util/notification_digest.dart';
import '../../util/tl_digest.dart';
import '../api/i_notifier_provider.dart';
import '../api/misskey_provider.dart';
import '../llm/llm_service_provider.dart';
import '../llm/llm_settings_notifier_provider.dart';
import '../muted_words_notifier_provider.dart';
import '../tempura_capabilities_provider.dart';
import 'tl_digest_settings_notifier_provider.dart';

part 'tl_digest_service_provider.g.dart';

class TlDigestServiceException implements Exception {
  const new(this.message, {this.isConfigError = false});

  final String message;
  final bool isConfigError;

  @override
  String toString() => message;
}

class const TlDigestPendingCountResult({
  required final int count,
  required final bool truncated,
});

class const TlDigestRunResult({
  required final List<NotificationDigestTopic> topics,
  required final String? fallbackText,
  required final int noteCount,
  required final bool scanTruncated,
  required final int generatedAt,
  required final int since,
  required final int until,
});

class _TlDigestFilterContext {
  const new({
    required this.settings,
    required this.meId,
    required this.destination,
    required this.allowedVisibilities,
    required this.cwMode,
    required this.userFilterMode,
    required this.userFilterUserIds,
    required this.mutedWords,
    required this.hardMutedWords,
  });

  final TempuraTlDigestSettings settings;
  final String? meId;
  final String? destination;
  final List<TlDigestVisibility> allowedVisibilities;
  final TlDigestCwMode cwMode;
  final TlDigestUserFilterMode userFilterMode;
  final List<String> userFilterUserIds;
  final List<MuteWord> mutedWords;
  final List<MuteWord> hardMutedWords;

  bool get isEmptyAllowList =>
      userFilterMode == TlDigestUserFilterMode.allow &&
      userFilterUserIds.isEmpty;

  String privacySnapshot() {
    String muteWordKey(MuteWord word) {
      return jsonEncode({
        if (word.content != null) 'content': word.content,
        if (word.regExp != null) 'regExp': word.regExp,
      });
    }

    final sortedUserIds = [...userFilterUserIds]..sort();
    return jsonEncode({
      'destination': destination,
      'visibilities': allowedVisibilities.map((v) => v.name).toList(),
      'cwMode': cwMode.name,
      'userFilterMode': userFilterMode.name,
      'userFilterUserIds': sortedUserIds,
      'includeRenotes': settings.includeRenotes,
      'mutedWords': mutedWords.map(muteWordKey).toList()..sort(),
      'hardMutedWords': hardMutedWords.map(muteWordKey).toList()..sort(),
    });
  }

  PreparedTlDigest prepare(List<Note> notes, {int? maxNotes}) {
    return prepareNotesForTlDigest(
      notes,
      meId: meId,
      allowedVisibilities: allowedVisibilities,
      cwMode: cwMode,
      includeRenotes: settings.includeRenotes,
      mutedWords: mutedWords,
      hardMutedWords: hardMutedWords,
      userFilterMode: userFilterMode,
      userFilterUserIds: userFilterUserIds,
      maxPreparedNotes: maxNotes ?? tlDigestMaxPreparedNotes,
    );
  }
}

@Riverpod(keepAlive: true)
TempuraTlDigestService tempuraTlDigestService(Ref ref, Account account) {
  return TempuraTlDigestService(ref: ref, account: account);
}

class TempuraTlDigestService {
  new({required this.ref, required this.account});

  final Ref ref;
  final Account account;

  List<TlDigestVisibility> _normalizeVisibilities(List<String> values) {
    final result = <TlDigestVisibility>[];
    for (final value in values) {
      final visibility = switch (value) {
        'public' => TlDigestVisibility.public,
        'public_non_ltl' => TlDigestVisibility.publicNonLtl,
        'home' => TlDigestVisibility.home,
        'followers' => TlDigestVisibility.followers,
        _ => null,
      };
      if (visibility != null && !result.contains(visibility)) {
        result.add(visibility);
      }
    }
    return result;
  }

  TlDigestCwMode _normalizeCwMode(String value) {
    return switch (value) {
      'exclude' => TlDigestCwMode.exclude,
      'include' => TlDigestCwMode.include,
      _ => TlDigestCwMode.cwOnly,
    };
  }

  TlDigestUserFilterMode _normalizeUserFilterMode(String value) {
    return switch (value) {
      'block' => TlDigestUserFilterMode.block,
      'allow' => TlDigestUserFilterMode.allow,
      _ => TlDigestUserFilterMode.off,
    };
  }

  List<String> _normalizeFilterUserIds(List<String> values) {
    final result = <String>[];
    for (final value in values) {
      final id = value.trim();
      if (id.isNotEmpty &&
          !result.contains(id) &&
          result.length < tlDigestMaxFilterUsers) {
        result.add(id);
      }
    }
    return result;
  }

  String _baseEndpoint(String baseUrl) {
    var base = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (base.endsWith('/chat/completions')) {
      base = base.substring(0, base.length - '/chat/completions'.length);
    } else if (base.endsWith('/models')) {
      base = base.substring(0, base.length - '/models'.length);
    }
    return base;
  }

  bool _isValidDirectBaseUrl(String baseUrl) {
    final uri = Uri.tryParse(baseUrl.trim());
    if (uri == null || uri.host.isEmpty) return false;
    final loopback =
        uri.host == 'localhost' ||
        uri.host == '::1' ||
        uri.host.startsWith('127.');
    return uri.isScheme('https') || loopback && uri.isScheme('http');
  }

  Future<String?> llmDestination() async {
    final settings = ref.read(tempuraLlmSettingsNotifierProvider(account));
    switch (settings.mode) {
      case TempuraLlmMode.server:
        final capabilities = await ref.read(
          tempuraCapabilitiesProvider(account).future,
        );
        if (!capabilities.serverLlm ||
            capabilities.serverOpenAIDestinationId == null) {
          return null;
        }
        return 'server:${capabilities.serverOpenAIDestinationId}';
      case TempuraLlmMode.serverRelayedUser:
        final capabilities = await ref.read(
          tempuraCapabilitiesProvider(account).future,
        );
        if (!capabilities.relayedUserLlm ||
            !_isValidDirectBaseUrl(settings.baseUrl)) {
          return null;
        }
        final apiKey = await ref.read(
          tempuraLlmApiKeyNotifierProvider(account, settings.baseUrl).future,
        );
        if (apiKey == null || apiKey.isEmpty) return null;
        return 'serverRelayed:${_baseEndpoint(settings.baseUrl)}';
      case TempuraLlmMode.direct:
        if (!_isValidDirectBaseUrl(settings.baseUrl)) return null;
        final apiKey = await ref.read(
          tempuraLlmApiKeyNotifierProvider(account, settings.baseUrl).future,
        );
        if (apiKey == null || apiKey.isEmpty) return null;
        return 'direct:${_baseEndpoint(settings.baseUrl)}';
    }
  }

  Future<_TlDigestFilterContext> _resolveFilter() async {
    final settings = ref.read(tempuraTlDigestSettingsNotifierProvider(account));
    final me = await ref.read(iNotifierProvider(account).future);
    var visibilities = _normalizeVisibilities(settings.visibilities);
    final destination = await llmDestination();
    if (visibilities.contains(TlDigestVisibility.followers)) {
      visibilities = applyTlDigestFollowersConsent(
        visibilities,
        settings.followersConsentDestination,
        destination,
      );
    }
    return _TlDigestFilterContext(
      settings: settings,
      meId: me?.id,
      destination: destination,
      allowedVisibilities: visibilities,
      cwMode: _normalizeCwMode(settings.cwMode),
      userFilterMode: _normalizeUserFilterMode(settings.userFilterMode),
      userFilterUserIds: _normalizeFilterUserIds(settings.userFilterUserIds),
      mutedWords: List.of(ref.read(mutedWordsNotifierProvider(account))),
      hardMutedWords: List.of(
        ref.read(mutedWordsNotifierProvider(account, hardMute: true)),
      ),
    );
  }

  String _currentPrivacySnapshot({String? destination, String? meId}) {
    final settings = ref.read(tempuraTlDigestSettingsNotifierProvider(account));
    var visibilities = _normalizeVisibilities(settings.visibilities);
    if (visibilities.contains(TlDigestVisibility.followers)) {
      visibilities = applyTlDigestFollowersConsent(
        visibilities,
        settings.followersConsentDestination,
        destination,
      );
    }
    return _TlDigestFilterContext(
      settings: settings,
      meId: meId,
      destination: destination,
      allowedVisibilities: visibilities,
      cwMode: _normalizeCwMode(settings.cwMode),
      userFilterMode: _normalizeUserFilterMode(settings.userFilterMode),
      userFilterUserIds: _normalizeFilterUserIds(settings.userFilterUserIds),
      mutedWords: List.of(ref.read(mutedWordsNotifierProvider(account))),
      hardMutedWords: List.of(
        ref.read(mutedWordsNotifierProvider(account, hardMute: true)),
      ),
    ).privacySnapshot();
  }

  Future<TlDigestScanResult> _scan({
    required TlDigestWindow window,
    required bool includeRenotes,
    required bool Function(List<Note> notes) isEnough,
    CancelToken? cancelToken,
  }) {
    final misskey = ref.read(misskeyProvider(account));
    return scanTlDigestWindow(
      window: window,
      includeRenotes: includeRenotes,
      isEnough: isEnough,
      cancelToken: cancelToken,
      now: () => DateTime.now(),
      fetchTimeline: ({required limit, untilId, untilDate, cancelToken}) =>
          misskey.notes.homeTimeline(
            NotesTimelineRequest(
              limit: limit,
              untilId: untilId,
              untilDate: untilDate,
              withRenotes: includeRenotes,
              includeMyRenotes: false,
              includeRenotedMyNotes: false,
            ),
            cancelToken: cancelToken,
          ),
    );
  }

  Future<TlDigestPendingCountResult> pendingCount({
    required TlDigestWindow window,
    CancelToken? cancelToken,
  }) async {
    final filter = await _resolveFilter();
    if (filter.isEmptyAllowList || filter.allowedVisibilities.isEmpty) {
      return const TlDigestPendingCountResult(count: 0, truncated: false);
    }

    int countPrepared(List<Note> notes) {
      return filter
          .prepare(notes, maxNotes: tlDigestPendingCountCap)
          .prepared
          .length;
    }

    final scan = await _scan(
      window: window,
      includeRenotes: filter.settings.includeRenotes,
      isEnough: (notes) => countPrepared(notes) >= tlDigestPendingCountCap,
      cancelToken: cancelToken,
    );
    final count = countPrepared(scan.notes);
    return TlDigestPendingCountResult(
      count: count,
      truncated: !scan.complete || count >= tlDigestPendingCountCap,
    );
  }

  Future<TlDigestRunResult> run({
    required TlDigestWindow window,
    CancelToken? cancelToken,
  }) async {
    final initial = await _resolveFilter();
    final generatedAt = DateTime.now().millisecondsSinceEpoch;
    if (initial.destination == null) {
      throw const TlDigestServiceException(
        'LLM destination is not configured',
        isConfigError: true,
      );
    }

    TlDigestRunResult emptyResult({required bool scanTruncated}) {
      return TlDigestRunResult(
        topics: const [],
        fallbackText: null,
        noteCount: 0,
        scanTruncated: scanTruncated,
        generatedAt: generatedAt,
        since: window.since,
        until: window.until,
      );
    }

    if (initial.isEmptyAllowList || initial.allowedVisibilities.isEmpty) {
      return emptyResult(scanTruncated: false);
    }

    final maxNotes = initial.settings.maxNotes.clamp(
      1,
      tlDigestPendingCountCap,
    );
    final scan = await _scan(
      window: window,
      includeRenotes: initial.settings.includeRenotes,
      isEnough: (notes) =>
          initial.prepare(notes, maxNotes: maxNotes).prepared.length >=
          maxNotes,
      cancelToken: cancelToken,
    );

    final latest = await _resolveFilter();
    if (latest.destination == null) {
      throw const TlDigestServiceException(
        'LLM destination is not configured',
        isConfigError: true,
      );
    }
    if (latest.privacySnapshot() != initial.privacySnapshot()) {
      throw const TlDigestServiceException('TL digest settings changed');
    }

    final prepared = latest.prepare(scan.notes, maxNotes: maxNotes);
    if (prepared.prepared.isEmpty) {
      return emptyResult(scanTruncated: !scan.complete);
    }

    final verified = await _resolveFilter();
    if (verified.privacySnapshot() != latest.privacySnapshot()) {
      throw const TlDigestServiceException('TL digest settings changed');
    }

    final response = await ref
        .read(tempuraLlmServiceProvider(account))
        .generate(
          text: prepared.promptInput,
          prompt: buildTlDigestSystemInstruction(
            customPrompt: verified.settings.prompt,
            systemPrompt: tempuraLlmPrompt(
              ref.read(tempuraLlmSettingsNotifierProvider(account)),
              tempuraLlmSystemPromptKey,
            ),
          ),
          purpose: 'tl-digest',
          cancelToken: cancelToken,
          verifyBeforeSend: () {
            final currentSnapshot = _currentPrivacySnapshot(
              destination: verified.destination,
              meId: verified.meId,
            );
            if (currentSnapshot != verified.privacySnapshot()) {
              throw const TlDigestServiceException(
                'TL digest settings changed',
              );
            }
          },
        );
    final parsed = parseTlDigestResponse(response, prepared.refMap);
    if (parsed == null) {
      throw const TlDigestServiceException('Invalid TL digest response');
    }
    return TlDigestRunResult(
      topics: parsed.topics,
      fallbackText: parsed.fallbackText,
      noteCount: prepared.prepared.length,
      scanTruncated: !scan.complete,
      generatedAt: generatedAt,
      since: window.since,
      until: window.until,
    );
  }
}
