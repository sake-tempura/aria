import 'package:aria/util/note_visibility_policy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:misskey_dart/misskey_dart.dart';

void main() {
  test('keeps visibility unchanged for permissive policies', () {
    expect(
      resolveNoteVisibilityForCreate(visibility: NoteVisibility.public),
      NoteVisibility.public,
    );
    expect(
      resolveNoteVisibilityForCreate(visibility: NoteVisibility.publicNonLtl),
      NoteVisibility.publicNonLtl,
    );
    expect(
      resolveNoteVisibilityForCreate(visibility: NoteVisibility.home),
      NoteVisibility.home,
    );
  });

  test('applies public and home role policy downgrades', () {
    const policies = UserPolicies(canPublicNote: false, canHomeNote: false);
    expect(
      resolveNoteVisibilityForCreate(
        visibility: NoteVisibility.public,
        policies: policies,
      ),
      NoteVisibility.followers,
    );
    expect(
      resolveNoteVisibilityForCreate(
        visibility: NoteVisibility.home,
        policies: policies,
      ),
      NoteVisibility.followers,
    );
  });

  test('downgrades public non-ltl only when its policy denies it', () {
    const policies = UserPolicies(canPublicNonLtlNote: false);
    expect(
      resolveNoteVisibilityForCreate(
        visibility: NoteVisibility.publicNonLtl,
        policies: policies,
      ),
      NoteVisibility.home,
    );
    expect(
      resolveNoteVisibilityForCreate(
        visibility: NoteVisibility.publicNonLtl,
        policies: const UserPolicies(
          canPublicNonLtlNote: false,
          canHomeNote: false,
        ),
      ),
      NoteVisibility.followers,
    );
  });

  test('sensitive words take precedence over individual public policies', () {
    const policies = UserPolicies(canPublicNote: false, canHomeNote: false);
    expect(
      resolveNoteVisibilityForCreate(
        visibility: NoteVisibility.publicNonLtl,
        policies: policies,
        containsSensitiveWords: true,
      ),
      NoteVisibility.followers,
    );
  });

  test('renote constraints keep public non-ltl for followers targets', () {
    expect(
      resolveNoteVisibilityForCreate(
        visibility: NoteVisibility.public,
        renoteVisibility: NoteVisibility.followers,
      ),
      NoteVisibility.followers,
    );
    expect(
      resolveNoteVisibilityForCreate(
        visibility: NoteVisibility.home,
        renoteVisibility: NoteVisibility.followers,
      ),
      NoteVisibility.followers,
    );
    expect(
      resolveNoteVisibilityForCreate(
        visibility: NoteVisibility.publicNonLtl,
        renoteVisibility: NoteVisibility.followers,
      ),
      NoteVisibility.publicNonLtl,
    );
  });

  test('reply constraints treat public non-ltl as public except specified', () {
    expect(
      resolveNoteVisibilityForCreate(
        visibility: NoteVisibility.publicNonLtl,
        replyVisibility: NoteVisibility.followers,
      ),
      NoteVisibility.followers,
    );
    expect(
      resolveNoteVisibilityForCreate(
        visibility: NoteVisibility.publicNonLtl,
        replyVisibility: NoteVisibility.home,
      ),
      NoteVisibility.home,
    );
    expect(
      resolveNoteVisibilityForCreate(
        visibility: NoteVisibility.publicNonLtl,
        replyVisibility: NoteVisibility.specified,
      ),
      NoteVisibility.specified,
    );
  });

  test('skips role downgrades inside channels but still applies targets', () {
    const policies = UserPolicies(canPublicNote: false, canHomeNote: false);
    expect(
      resolveNoteVisibilityForCreate(
        visibility: NoteVisibility.public,
        policies: policies,
        hasChannel: true,
      ),
      NoteVisibility.public,
    );
    expect(
      resolveNoteVisibilityForCreate(
        visibility: NoteVisibility.public,
        policies: policies,
        hasChannel: true,
        replyVisibility: NoteVisibility.followers,
      ),
      NoteVisibility.followers,
    );
  });
  test('selection validity follows the resolved visibility', () {
    expect(
      canSelectVisibilityForCreate(
        visibility: NoteVisibility.publicNonLtl,
        renoteVisibility: NoteVisibility.followers,
      ),
      isTrue,
    );
    expect(
      canSelectVisibilityForCreate(
        visibility: NoteVisibility.public,
        renoteVisibility: NoteVisibility.followers,
      ),
      isFalse,
    );
    expect(
      canSelectVisibilityForCreate(
        visibility: NoteVisibility.specified,
        replyVisibility: NoteVisibility.specified,
      ),
      isTrue,
    );
    expect(
      canSelectVisibilityForCreate(
        visibility: NoteVisibility.publicNonLtl,
        replyVisibility: NoteVisibility.specified,
      ),
      isFalse,
    );
  });
}
