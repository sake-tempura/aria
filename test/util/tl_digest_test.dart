import 'package:aria/model/tempura/tl_digest_settings.dart';
import 'package:aria/util/tl_digest.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../test_util/dummy_drive_file.dart';
import '../test_util/dummy_note.dart';
import '../test_util/dummy_user_lite.dart';

Note note(
  String id,
  String? text, {
  DateTime? createdAt,
  String userId = 'user',
  String username = 'user',
  NoteVisibility visibility = NoteVisibility.public,
  bool localOnly = false,
  String? cw,
  List<DriveFile> files = const [],
  Note? renote,
  String? renoteId,
  bool? isHidden,
}) {
  return dummyNote.copyWith(
    id: id,
    createdAt: createdAt ?? DateTime.fromMillisecondsSinceEpoch(1000),
    text: text,
    cw: cw,
    user: dummyUserLite.copyWith(id: userId, username: username),
    userId: userId,
    visibility: visibility,
    localOnly: localOnly,
    files: files,
    fileIds: files.map((file) => file.id).toList(),
    renote: renote,
    renoteId: renoteId,
    isHidden: isHidden,
  );
}

void main() {
  test('followers consent is tied to the current destination', () {
    const visibilities = [
      TlDigestVisibility.public,
      TlDigestVisibility.followers,
    ];

    expect(
      applyTlDigestFollowersConsent(visibilities, 'dest-a', 'dest-a'),
      contains(TlDigestVisibility.followers),
    );
    expect(
      applyTlDigestFollowersConsent(visibilities, 'dest-a', 'dest-b'),
      isNot(contains(TlDigestVisibility.followers)),
    );
    expect(
      applyTlDigestFollowersConsent(visibilities, null, 'dest-a'),
      isNot(contains(TlDigestVisibility.followers)),
    );
  });

  test('preparation excludes private local hidden and self notes', () {
    final prepared = prepareNotesForTlDigest(
      [
        note('public', 'public text'),
        note('direct', 'direct secret', visibility: NoteVisibility.specified),
        note('local', 'local secret', localOnly: true),
        note('hidden', 'hidden secret', isHidden: true),
        note('mine', 'my text', userId: 'me'),
      ],
      meId: 'me',
      allowedVisibilities: TlDigestVisibility.values,
    );

    expect(prepared.prepared, hasLength(1));
    expect(prepared.promptInput, contains('public text'));
    expect(prepared.promptInput, isNot(contains('secret')));
    expect(prepared.promptInput, isNot(contains('my text')));
  });

  test('preparation handles semi-public wire form and cw modes', () {
    final semiPublic = note(
      'semi',
      'semi public text',
    ).copyWith(dontShowOnLtl: true);
    final withCw = note('cw', 'cw body', cw: 'cw title');

    final semiOnly = prepareNotesForTlDigest(
      [semiPublic, withCw],
      allowedVisibilities: const [TlDigestVisibility.publicNonLtl],
      cwMode: TlDigestCwMode.include,
    );
    expect(semiOnly.prepared.map((item) => item.noteId), ['semi']);

    final cwOnly = prepareNotesForTlDigest([
      withCw,
    ], allowedVisibilities: TlDigestVisibility.values);
    expect(cwOnly.promptInput, contains('[CW: cw title]'));
    expect(cwOnly.promptInput, isNot(contains('cw body')));

    final excluded = prepareNotesForTlDigest(
      [withCw],
      allowedVisibilities: TlDigestVisibility.values,
      cwMode: TlDigestCwMode.exclude,
    );
    expect(excluded.prepared, isEmpty);
  });

  test('pure renotes aggregate and user allow filter checks both authors', () {
    final original = note(
      'original',
      'original text',
      createdAt: DateTime.fromMillisecondsSinceEpoch(1000),
      userId: 'author',
      username: 'author',
    );
    Note pure(String id, String userId, int time) {
      return note(
        id,
        null,
        createdAt: DateTime.fromMillisecondsSinceEpoch(time),
        userId: userId,
        username: userId,
        renote: original,
        renoteId: original.id,
      ).copyWith(text: null, cw: null, files: []);
    }

    final prepared = prepareNotesForTlDigest([
      pure('rn1', 'renoter1', 3000),
      pure('rn2', 'renoter2', 2000),
    ], allowedVisibilities: TlDigestVisibility.values);
    expect(prepared.prepared, hasLength(1));
    expect(prepared.prepared.single.noteId, 'original');
    expect(prepared.prepared.single.renoteCount, 2);
    expect(prepared.promptInput, contains('[RN×2]'));

    final allowed = prepareNotesForTlDigest(
      [pure('rn1', 'renoter1', 3000)],
      allowedVisibilities: TlDigestVisibility.values,
      userFilterMode: TlDigestUserFilterMode.allow,
      userFilterUserIds: const ['author'],
    );
    expect(allowed.prepared, isEmpty);

    final blocked = prepareNotesForTlDigest(
      [pure('rn1', 'renoter1', 3000)],
      allowedVisibilities: TlDigestVisibility.values,
      userFilterMode: TlDigestUserFilterMode.block,
      userFilterUserIds: const ['renoter1'],
    );
    expect(blocked.prepared, isEmpty);
  });

  test('preparation can exclude pure renotes and empty visibility set', () {
    final original = note('original', 'original text');
    final pure = note(
      'rn1',
      null,
      userId: 'renoter',
      username: 'renoter',
      renote: original,
      renoteId: original.id,
    ).copyWith(text: null, cw: null, files: []);

    expect(
      prepareNotesForTlDigest(
        [pure],
        allowedVisibilities: TlDigestVisibility.values,
        includeRenotes: false,
      ).prepared,
      isEmpty,
    );
    expect(
      prepareNotesForTlDigest([
        original,
      ], allowedVisibilities: const []).prepared,
      isEmpty,
    );
  });

  test('word mute covers text captions and poll choices', () {
    final mutedFile = dummyDriveFile.copyWith(
      id: 'file',
      comment: 'sensitive topic caption',
      isSensitive: false,
    );
    const muted = MuteWord(content: ['sensitive topic']);

    expect(
      prepareNotesForTlDigest(
        [
          note('file', 'body', files: [mutedFile]),
        ],
        allowedVisibilities: TlDigestVisibility.values,
        mutedWords: [muted],
      ).prepared,
      isEmpty,
    );
    expect(
      prepareNotesForTlDigest(
        [note('normal', 'ordinary body')],
        allowedVisibilities: TlDigestVisibility.values,
        mutedWords: [muted],
      ).prepared,
      hasLength(1),
    );
  });

  test('sensitive file captions are not sent but normal captions are', () {
    final sensitive = dummyDriveFile.copyWith(
      id: 'sensitive',
      comment: 'secret alt',
      isSensitive: true,
    );
    final normal = dummyDriveFile.copyWith(
      id: 'normal',
      comment: 'normal alt',
      isSensitive: false,
    );

    final prepared = prepareNotesForTlDigest([
      note('files', 'body', files: [sensitive, normal]),
    ], allowedVisibilities: TlDigestVisibility.values);

    expect(prepared.promptInput, contains('normal alt'));
    expect(prepared.promptInput, isNot(contains('secret alt')));
  });

  test('scan stops at window start and paginates with untilId', () async {
    final calls = <(int?, String?, int?)>[];
    final notes = [
      note('n3', 'new', createdAt: DateTime.fromMillisecondsSinceEpoch(3000)),
      note('n2', 'mid', createdAt: DateTime.fromMillisecondsSinceEpoch(2000)),
      note('n1', 'old', createdAt: DateTime.fromMillisecondsSinceEpoch(999)),
    ];

    final result = await scanTlDigestWindow(
      window: const TlDigestWindow(since: 1000, until: 4000),
      includeRenotes: true,
      isEnough: (_) => false,
      now: () => DateTime.fromMillisecondsSinceEpoch(10000),
      fetchTimeline: ({required limit, untilId, untilDate, cancelToken}) async {
        calls.add((limit, untilId, untilDate?.millisecondsSinceEpoch));
        if (untilId == null) return notes.take(2);
        return notes.skip(2);
      },
    );

    expect(result.complete, isTrue);
    expect(result.notes.map((item) => item.id), ['n3', 'n2']);
    expect(calls.first.$3, 5000);
    expect(calls, hasLength(2));
    expect(calls.last.$2, 'n2');
  });

  test('scan stops early when enough notes are collected', () async {
    final result = await scanTlDigestWindow(
      window: const TlDigestWindow(since: 0, until: 4000),
      includeRenotes: true,
      isEnough: (notes) => notes.isNotEmpty,
      now: () => DateTime.fromMillisecondsSinceEpoch(10000),
      fetchTimeline:
          ({required limit, untilId, untilDate, cancelToken}) async => [
            note(
              'n1',
              'new',
              createdAt: DateTime.fromMillisecondsSinceEpoch(2000),
            ),
          ],
    );

    expect(result.complete, isFalse);
    expect(result.notes, hasLength(1));
  });

  test('scan observes an already cancelled token', () async {
    final cancelToken = CancelToken()..cancel('stop');

    await expectLater(
      scanTlDigestWindow(
        window: const TlDigestWindow(since: 0, until: 1),
        includeRenotes: true,
        isEnough: (_) => false,
        now: () => DateTime.fromMillisecondsSinceEpoch(1),
        cancelToken: cancelToken,
        fetchTimeline: ({
          required limit,
          untilId,
          untilDate,
          cancelToken,
        }) async => const <Note>[],
      ),
      throwsA(isA<DioException>()),
    );
  });

  test(
    'normalizes wire visibility names and preserves an explicit empty set',
    () {
      expect(
        normalizeTlDigestVisibilities(const [
          'public',
          'public_non_ltl',
          'public_non_ltl',
          'specified',
        ]),
        [TlDigestVisibility.public, TlDigestVisibility.publicNonLtl],
      );
      expect(normalizeTlDigestVisibilities(const []), isEmpty);
      expect(normalizeTlDigestVisibilities(null), [
        TlDigestVisibility.public,
        TlDigestVisibility.home,
      ]);
    },
  );

  test('parser resolves note references through the prepared ref map', () {
    final prepared = prepareNotesForTlDigest([
      note('note1', 'notable release discussion'),
    ], allowedVisibilities: TlDigestVisibility.values);
    final parsed = parseTlDigestResponse(
      '{"topics":[{"title":"Release","summary":"A release is being discussed.","refs":["n1"]}]}',
      prepared.refMap,
    );

    expect(parsed, isNotNull);
    expect(parsed!.topics.single.refs.single.noteId, 'note1');
  });

  test('digest settings survive a serialization round trip', () {
    const settings = TempuraTlDigestSettings(
      visibilities: ['public', 'followers'],
      cwMode: 'include',
      includeRenotes: false,
      userFilterMode: 'allow',
      userFilterUserIds: ['user1', 'user2'],
      prompt: 'focus on releases',
      followersConsentDestination: 'server:abc',
      maxNotes: 42,
      absenceThresholdMinutes: 30,
      autoGenerate: true,
    );

    final decoded = TempuraTlDigestSettings.decode(settings.encode());
    expect(decoded.visibilities, settings.visibilities);
    expect(decoded.cwMode, 'include');
    expect(decoded.includeRenotes, isFalse);
    expect(decoded.userFilterMode, 'allow');
    expect(decoded.userFilterUserIds, ['user1', 'user2']);
    expect(decoded.prompt, 'focus on releases');
    expect(decoded.followersConsentDestination, 'server:abc');
    expect(decoded.maxNotes, 42);
    expect(decoded.absenceThresholdMinutes, 30);
    expect(decoded.autoGenerate, isTrue);
  });

  test('prompt keeps schema and appends user preferences', () {
    final prompt = buildTlDigestSystemInstruction(
      customPrompt: 'Focus on releases',
      systemPrompt: 'Use concise Japanese',
    );

    expect(prompt, contains('"refs"'));
    expect(prompt, contains('Focus on releases'));
    expect(prompt, contains('Use concise Japanese'));
    expect(prompt, contains('Additional user preferences'));
  });
}
