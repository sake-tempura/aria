import 'dart:async';

import 'package:aria/util/future_with_dialog.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('futureWithDialog works with a persistent overlay context', (
    tester,
  ) async {
    late BuildContext pageContext;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            pageContext = context;
            return const SizedBox();
          },
        ),
      ),
    );

    final overlayState = Overlay.of(pageContext, rootOverlay: true);
    final uiContext = overlayState.context;
    final completer = Completer<String>();
    final resultFuture = futureWithDialog(
      uiContext,
      completer.future,
      overlayState: overlayState,
    );
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    completer.complete('ok');
    expect(await resultFuture, 'ok');
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);

    showDialog<void>(
      context: uiContext,
      builder: (context) => const AlertDialog(content: Text('dialog')),
    );
    await tester.pumpAndSettle();
    expect(find.text('dialog'), findsOneWidget);
    Navigator.of(tester.element(find.text('dialog'))).pop();
    await tester.pumpAndSettle();

    showModalBottomSheet<void>(
      context: uiContext,
      builder: (context) => const Text('sheet'),
    );
    await tester.pumpAndSettle();
    expect(find.text('sheet'), findsOneWidget);
  });

  testWidgets('futureWithCancelableDialog cancels operation token', (
    tester,
  ) async {
    late BuildContext pageContext;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            pageContext = context;
            return const SizedBox();
          },
        ),
      ),
    );

    final overlayState = Overlay.of(pageContext, rootOverlay: true);
    final uiContext = overlayState.context;
    final operationCompleter = Completer<String>();
    CancelToken? seenToken;
    final resultFuture = futureWithCancelableDialog(uiContext, (cancelToken) {
      seenToken = cancelToken;
      return operationCompleter.future;
    }, overlayState: overlayState);
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pump();

    expect(await resultFuture, isNull);
    expect(seenToken?.isCancelled, isTrue);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    operationCompleter.complete('late result');
    await tester.pumpAndSettle();
  });
}
