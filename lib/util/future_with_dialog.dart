import 'dart:async';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';

import '../i18n/strings.g.dart';
import '../view/dialog/error_message_dialog.dart';
import 'show_toast.dart';

Future<T?> futureWithDialog<T>(
  BuildContext context,
  Future<T>? future, {
  String? message,
  bool overlay = true,
  bool throwOnError = false,
  OverlayState? overlayState,
}) async {
  OverlayEntry? entry;
  if (overlay) {
    entry = OverlayEntry(
      builder: (context) => Stack(
        children: [
          ModalBarrier(color: Colors.black54, onDismiss: () => entry?.remove()),
          const Center(
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(32.0),
                child: CircularProgressIndicator(),
              ),
            ),
          ),
        ],
      ),
    );
    if (overlayState != null) {
      overlayState.insert(entry);
    } else {
      Overlay.of(context).insert(entry);
    }
  }
  try {
    final result = await future;
    try {
      entry?.remove();
    } catch (_) {}
    if (message != null) {
      showToast(context: context.mounted ? context : null, message: message);
    }
    return result;
  } catch (e, st) {
    try {
      entry?.remove();
    } catch (_) {}
    if (throwOnError) {
      rethrow;
    }
    if (!context.mounted) return null;
    await showErrorMessageDialog(context, error: e, stackTrace: st);
    return null;
  }
}

/// Runs [operation] behind a blocking progress overlay with a cancel button.
///
/// Cancellation completes this helper with `null` immediately and forwards a
/// Dio [CancelToken] to the operation. Late operation errors after explicit
/// cancellation are intentionally ignored because the user already abandoned
/// the operation.
Future<T?> futureWithCancelableDialog<T>(
  BuildContext context,
  Future<T> Function(CancelToken cancelToken) operation, {
  String? message,
  OverlayState? overlayState,
}) async {
  final cancelToken = CancelToken();
  final completer = Completer<T?>();
  var cancelRequested = false;
  OverlayEntry? entry;

  void removeEntry() {
    try {
      entry?.remove();
    } catch (_) {}
  }

  void cancel() {
    if (cancelRequested) return;
    cancelRequested = true;
    if (!cancelToken.isCancelled) {
      cancelToken.cancel('Operation cancelled by user');
    }
    removeEntry();
    if (!completer.isCompleted) {
      completer.complete(null);
    }
  }

  entry = OverlayEntry(
    builder: (context) => Stack(
      children: [
        const ModalBarrier(color: Colors.black54),
        Center(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16.0),
                  TextButton(onPressed: cancel, child: Text(t.misskey.cancel)),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
  if (overlayState != null) {
    overlayState.insert(entry);
  } else {
    Overlay.of(context).insert(entry);
  }

  unawaited(() async {
    try {
      final result = await operation(cancelToken);
      if (!completer.isCompleted) {
        completer.complete(result);
      }
    } catch (error, stackTrace) {
      if (!cancelRequested && !completer.isCompleted) {
        completer.completeError(error, stackTrace);
      }
    }
  }());

  try {
    final result = await completer.future;
    removeEntry();
    if (!cancelRequested && message != null) {
      showToast(context: context.mounted ? context : null, message: message);
    }
    return result;
  } catch (e, st) {
    removeEntry();
    if (!context.mounted) return null;
    await showErrorMessageDialog(context, error: e, stackTrace: st);
    return null;
  }
}
