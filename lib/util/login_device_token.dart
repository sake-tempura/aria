import 'package:shared_preferences/shared_preferences.dart';

String loginDeviceTokenKey(Uri serverUrl) {
  return 'loginDeviceToken:${serverUrl.authority}';
}

String? getLoginDeviceToken(SharedPreferencesWithCache prefs, Uri serverUrl) {
  try {
    return prefs.getString(loginDeviceTokenKey(serverUrl));
  } catch (_) {
    return null;
  }
}

Future<void> saveLoginDeviceToken(
  SharedPreferencesWithCache prefs,
  Uri serverUrl,
  String? deviceToken,
) async {
  if (deviceToken == null) {
    return;
  }
  try {
    await prefs.setString(loginDeviceTokenKey(serverUrl), deviceToken);
  } catch (_) {
    // Web does the same best-effort localStorage write.
  }
}
