import 'package:aria/model/account.dart';
import 'package:aria/util/notification_digest.dart';
import 'package:aria/view/dialog/notification_digest_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('notification digest dialog shows structured topics and refs', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: NotificationDigestDialog(
          account: Account(host: 'example.com', username: 'me'),
          digest: ParsedNotificationDigest(
            topics: [
              NotificationDigestTopic(
                title: 'Mentions',
                summary: 'Alice mentioned you',
                refs: [
                  NotificationDigestRef(
                    seqId: 'n1',
                    noteId: 'note1',
                    username: '@alice',
                  ),
                ],
              ),
            ],
            fallbackText: null,
          ),
        ),
      ),
    );

    expect(find.text('Mentions'), findsOneWidget);
    expect(find.text('Alice mentioned you'), findsOneWidget);
    expect(find.text('@alice'), findsOneWidget);
  });

  testWidgets('notification digest dialog shows fallback below topics', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: NotificationDigestDialog(
          account: Account(host: 'example.com', username: 'me'),
          digest: ParsedNotificationDigest(
            topics: [
              NotificationDigestTopic(
                title: 'Mentions',
                summary: 'Alice mentioned you',
                refs: [],
              ),
            ],
            fallbackText: 'Additional note',
          ),
        ),
      ),
    );

    expect(find.text('Mentions'), findsOneWidget);
    expect(find.text('Additional note'), findsOneWidget);
  });

  testWidgets('notification digest dialog shows fallback and empty states', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: NotificationDigestDialog(
          account: Account(host: 'example.com', username: 'me'),
          digest: ParsedNotificationDigest(
            topics: [],
            fallbackText: 'No notable activity',
          ),
        ),
      ),
    );
    expect(find.text('No notable activity'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(
        home: NotificationDigestDialog(
          account: Account(host: 'example.com', username: 'me'),
          digest: ParsedNotificationDigest(topics: [], fallbackText: null),
        ),
      ),
    );
    expect(find.text('No important notifications.'), findsOneWidget);
  });
}
