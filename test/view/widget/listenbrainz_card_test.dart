import 'package:aria/model/account.dart';
import 'package:aria/model/general_settings.dart';
import 'package:aria/provider/general_settings_notifier_provider.dart';
import 'package:aria/provider/listenbrainz_profile_provider.dart';
import 'package:aria/provider/shared_preferences_provider.dart';
import 'package:aria/util/listenbrainz.dart';
import 'package:aria/view/widget/listenbrainz_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../test_util/fake_shared_preferences.dart';

void main() {
  testWidgets('shows now-playing track and hides empty profile', (
    tester,
  ) async {
    final track = ListenBrainzProfileTrack(
      title: 'Song',
      artist: 'Artist',
      imageUrl: Uri.https('example.com', '/image.jpg'),
      musicbrainzUrl: Uri.https('musicbrainz.org', '/recording/recording-id'),
      listenbrainzUrl: Uri.https('listenbrainz.org', '/player', {
        'recording_mbids': 'recording-id',
      }),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(
            FakeSharedPreferences({}),
          ),
          listenBrainzProfileProvider('user')
              .overrideWithValue(AsyncData(track)),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: ListenBrainzCard(
              account: Account(host: 'misskey.tld'),
              username: 'user',
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Music'), findsOneWidget);
    expect(find.text('Now Playing: Song'), findsOneWidget);
    expect(find.text('Artist'), findsOneWidget);
    expect(find.byIcon(Icons.refresh), findsOneWidget);
    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    expect(find.byIcon(Icons.send), findsOneWidget);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(
            FakeSharedPreferences({}),
          ),
          listenBrainzProfileProvider('user')
              .overrideWithValue(const AsyncData(null)),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: ListenBrainzCard(
              account: Account(host: 'misskey.tld'),
              username: 'user',
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Music'), findsNothing);
    expect(find.text('Now Playing: Song'), findsNothing);
  });

  testWidgets('shows custom note format preview', (tester) async {
    final track = ListenBrainzProfileTrack(
      title: 'Song',
      artist: 'Artist',
      imageUrl: Uri.https('example.com', '/image.jpg'),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(
            FakeSharedPreferences({}),
          ),
          generalSettingsNotifierProvider.overrideWithValue(
            const GeneralSettings(
              listenbrainzNoteFormat: 'Playing {track_name} by {artist_name}',
            ),
          ),
          listenBrainzProfileProvider('user')
              .overrideWithValue(AsyncData(track)),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: ListenBrainzCard(
              account: Account(host: 'misskey.tld'),
              username: 'user',
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Playing Song by Artist'), findsOneWidget);
  });
}
