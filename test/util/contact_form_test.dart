import 'package:aria/util/contact_form.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:misskey_dart/misskey_dart.dart';

void main() {
  test('sorts enabled categories and resolves the default category', () {
    const categories = [
      MetaContactFormCategory(key: 'first', text: 'First', order: 1),
      MetaContactFormCategory(key: 'other', text: 'Other', order: 3),
      MetaContactFormCategory(
        key: 'default',
        text: 'Default',
        order: 2,
        isDefault: true,
      ),
      MetaContactFormCategory(
        key: 'disabled-default',
        text: 'Disabled',
        enabled: false,
        isDefault: true,
      ),
    ];

    expect(
      enabledContactFormCategories(categories).map((category) => category.key),
      ['first', 'default', 'other'],
    );
    expect(defaultContactFormCategory(categories), 'default');
  });

  test('falls back to other or the first enabled category', () {
    const other = MetaContactFormCategory(key: 'other', text: 'Other');
    const first = MetaContactFormCategory(key: 'first', text: 'First');

    expect(defaultContactFormCategory([first, other]), 'other');
    expect(defaultContactFormCategory([first]), 'first');
    expect(defaultContactFormCategory([]), isNull);
  });

  test('validates email addresses', () {
    expect(isValidContactFormEmail('user@example.com'), isTrue);
    expect(isValidContactFormEmail('user+tag@example.co.jp'), isTrue);
    expect(isValidContactFormEmail('invalid'), isFalse);
    expect(isValidContactFormEmail('user@'), isFalse);
  });

  test('validates and normalizes Misskey usernames', () {
    expect(isValidContactFormMisskeyUsername('user@example.com'), isTrue);
    expect(isValidContactFormMisskeyUsername('@user@example.com'), isTrue);
    expect(
      normalizeContactFormMisskeyUsername('@user@example.com'),
      'user@example.com',
    );
    expect(isValidContactFormMisskeyUsername('user'), isFalse);
    expect(isValidContactFormMisskeyUsername('@user@example'), isFalse);
  });
}
