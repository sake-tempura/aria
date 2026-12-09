import 'package:misskey_dart/misskey_dart.dart';

final _emailRegex = RegExp(
  r"^[a-zA-Z0-9.!#$%&'*+/=?^_`{|}~-]+@[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?(?:\.[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?)*$",
);
final _misskeyUsernameRegex = RegExp(
  r'^[a-zA-Z0-9_-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
);

List<MetaContactFormCategory> enabledContactFormCategories(
  Iterable<MetaContactFormCategory> categories,
) {
  return categories.where((category) => category.enabled).toList()
    ..sort((a, b) => a.order.compareTo(b.order));
}

String? defaultContactFormCategory(
  Iterable<MetaContactFormCategory> categories,
) {
  final enabledCategories = enabledContactFormCategories(categories);
  return enabledCategories
          .where((category) => category.isDefault)
          .firstOrNull
          ?.key ??
      enabledCategories
          .where((category) => category.key == 'other')
          .firstOrNull
          ?.key ??
      enabledCategories.firstOrNull?.key;
}

String normalizeContactFormMisskeyUsername(String input) {
  return input.trim().replaceFirst(RegExp('^@'), '');
}

bool isValidContactFormEmail(String input) {
  return _emailRegex.hasMatch(input.trim());
}

bool isValidContactFormMisskeyUsername(String input) {
  return _misskeyUsernameRegex.hasMatch(
    normalizeContactFormMisskeyUsername(input),
  );
}
