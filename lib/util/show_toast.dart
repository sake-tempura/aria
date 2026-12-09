import 'package:flutter/foundation.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:material_ui/material_ui.dart';

void showToast({
  required BuildContext? context,
  required String message,
  Duration? duration,
}) {
  if (defaultTargetPlatform case TargetPlatform.android || TargetPlatform.iOS) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: duration != null && duration > const Duration(seconds: 5)
          ? Toast.LENGTH_LONG
          : Toast.LENGTH_SHORT,
    ).ignore();
  } else if (context != null) {
    final snackBar = SnackBar(
      content: Text(message),
      duration: duration ?? const Duration(seconds: 4),
    );
    ScaffoldMessenger.of(context).showSnackBar(snackBar);
  }
}
