import 'package:aria/view/dialog/profile_counts_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

void main() {
  testWidgets('profile counts dialog returns only changed counts', (
    tester,
  ) async {
    IProfileCountsControlRequest? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                result = await showDialog<IProfileCountsControlRequest>(
                  context: context,
                  builder: (context) => const ProfileCountsDialog(
                    initialFollowersCount: 10,
                    initialFollowingCount: 20,
                    initialNotesCount: 30,
                  ),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), '12');
    await tester.tap(find.text('Update'));
    await tester.pumpAndSettle();

    expect(result?.followersCount, 12);
    expect(result?.followingCount, isNull);
    expect(result?.notesCount, isNull);
  });

  testWidgets('profile counts dialog rejects unchanged values', (tester) async {
    IProfileCountsControlRequest? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                result = await showDialog<IProfileCountsControlRequest>(
                  context: context,
                  builder: (context) => const ProfileCountsDialog(
                    initialFollowersCount: 10,
                    initialFollowingCount: 20,
                    initialNotesCount: 30,
                  ),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Update'));
    await tester.pumpAndSettle();

    expect(result, isNull);
    expect(find.text('Change at least one count.'), findsOneWidget);
  });

  testWidgets('profile counts dialog rejects empty values', (tester) async {
    IProfileCountsControlRequest? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                result = await showDialog<IProfileCountsControlRequest>(
                  context: context,
                  builder: (context) => const ProfileCountsDialog(
                    initialFollowersCount: 10,
                    initialFollowingCount: 20,
                    initialNotesCount: 30,
                  ),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), '');
    await tester.tap(find.text('Update'));
    await tester.pumpAndSettle();

    expect(result, isNull);
    expect(
      find.text('Enter all counts as non-negative integers.'),
      findsOneWidget,
    );
  });
}
