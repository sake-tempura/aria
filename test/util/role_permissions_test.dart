import 'package:aria/util/role_permissions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../test_util/dummy_me_detailed.dart';
import '../test_util/dummy_note.dart';

void main() {
  group('canCreateNoteWithPolicy', () {
    test('allows notes when the policy is absent', () {
      expect(canCreateNoteWithPolicy(null), isTrue);
      expect(canCreateNoteWithPolicy(dummyMeDetailed), isTrue);
    });

    test('denies notes only for non-admin users', () {
      final user = dummyMeDetailed.copyWith(
        policies: const UserPolicies(canCreateNote: false),
      );
      expect(canCreateNoteWithPolicy(user), isFalse);
      expect(canCreateNoteWithPolicy(user.copyWith(isAdmin: true)), isTrue);
    });
  });

  group('canFollowWithPolicy', () {
    test('denies follows only for non-admin users', () {
      final user = dummyMeDetailed.copyWith(
        policies: const UserPolicies(canFollow: false),
      );
      expect(canFollowWithPolicy(user), isFalse);
      expect(canFollowWithPolicy(user.copyWith(isAdmin: true)), isTrue);
    });
  });

  test('canHomeNoteWithPolicy is permissive for older servers', () {
    expect(canHomeNoteWithPolicy(dummyMeDetailed), isTrue);
    expect(
      canHomeNoteWithPolicy(
        dummyMeDetailed.copyWith(
          policies: const UserPolicies(canHomeNote: false),
        ),
      ),
      isFalse,
    );
  });

  test('canSearchUsersWithPolicy uses meta for guests and user policies when signed in', () {
    const meta = MetaResponse(policies: UserPolicies(canSearchUsers: false));
    expect(canSearchUsersWithPolicy(meta: meta), isFalse);
    expect(
      canSearchUsersWithPolicy(
        i: dummyMeDetailed.copyWith(
          policies: const UserPolicies(canSearchUsers: false),
        ),
      ),
      isFalse,
    );
    expect(canSearchUsersWithPolicy(i: dummyMeDetailed), isTrue);
  });

  group('reaction policy', () {
    test('uses the legacy myReaction fallback and clamps the limit', () {
      final user = dummyMeDetailed.copyWith(
        policies: const UserPolicies(reactionsPerNoteLimit: 25),
      );
      expect(reactionsPerNoteLimitWithPolicy(user), 20);

      final legacyNote = dummyNote.copyWith(myReaction: '❤');
      expect(noteMyReactions(legacyNote), ['❤']);
      expect(canAddReactionWithPolicy(user, legacyNote), isTrue);

      final limitedUser = dummyMeDetailed.copyWith(
        policies: const UserPolicies(reactionsPerNoteLimit: 1),
      );
      expect(canAddReactionWithPolicy(limitedUser, legacyNote), isFalse);
      expect(canAddReactionWithPolicy(limitedUser, dummyNote), isTrue);
    });

    test('counts distinct multiple reactions', () {
      final note = dummyNote.copyWith(myReactions: ['❤', '❤', '👍']);
      expect(
        canAddReactionWithPolicy(
          dummyMeDetailed.copyWith(
            policies: const UserPolicies(reactionsPerNoteLimit: 2),
          ),
          note,
        ),
        isFalse,
      );
    });

    test('normalizes local host variants when counting reactions', () {
      final note = dummyNote.copyWith(
        myReactions: [':emoji:', ':emoji@.:', '👍'],
      );
      expect(
        canAddReactionWithPolicy(
          dummyMeDetailed.copyWith(
            policies: const UserPolicies(reactionsPerNoteLimit: 2),
          ),
          note,
        ),
        isFalse,
      );
      expect(
        canAddReactionWithPolicy(
          dummyMeDetailed.copyWith(
            policies: const UserPolicies(reactionsPerNoteLimit: 3),
          ),
          note,
        ),
        isTrue,
      );
    });
  });
}
