import 'dart:async';

import 'package:aria/model/external_info_settings.dart';
import 'package:aria/util/earthquake_additional_feeds.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> tsunamiPayload({
  String status = 'active',
  String level = 'warning',
  String reportId = 'report-1',
  bool trusted = true,
  String? validUntil = '2026-01-01T13:00:00+09:00',
}) {
  return {
    'type': 'jma_tsunami',
    'status': status,
    'trusted': trusted,
    'validUntil': validUntil,
    'report': {
      'id': reportId,
      'eventIds': ['tsunami-event-1'],
      'time': '2026/01/01 12:00:00',
      'title': '津波警報',
    },
    'areas': [
      {
        'name': '千葉県九十九里・外房',
        'level': level,
        'maxWave': {'text': '3m'},
      },
    ],
    'comments': {'warning': '津波警報が発表されました。   沿岸部から離れてください。'},
  };
}

Map<String, Object?> earthquakeInfoPayload({
  String eventId = 'eq-1',
  String shindo = '4',
  String info = '',
}) {
  return {
    'type': 'jma_eqlist',
    'No1': {
      'Title': '地震情報',
      'EventID': eventId,
      'time': '2026/01/01 12:34',
      'time_full': '2026/01/01 12:34:56',
      'location': '千葉県東方沖',
      'magnitude': '5.5',
      'shindo': shindo,
      'depth': '30km',
      'latitude': '35.0',
      'longitude': '140.0',
      'info': info,
    },
  };
}

Map<String, Object?> specialEqPayload({
  String id = 'special-1',
  String product = 'VYSE50',
  String text = '臨時情報が発表されました。',
}) {
  return {
    'type': 'jma_special_eq',
    'reports': [
      <String, Object?>{
        'id': id,
        'product': product,
        'time': '2026/01/01 12:34:56',
        'status': '発表',
        'kind': '調査中',
        'text': text,
        'notice': '今後の情報に注意してください。',
      },
    ],
  };
}

void main() {
  final now = DateTime.utc(2026, 1, 1, 3, 30).millisecondsSinceEpoch;

  group('tsunami', () {
    test('validates and formats warning messages', () {
      final data = normalizeWolfxTsunamiData(tsunamiPayload())!;

      expect(validateWolfxTsunamiData(tsunamiPayload()), isTrue);
      expect(highestWolfxTsunamiLevel(data.areas), 'warning');
      expect(
        formatTsunamiMessage(data),
        '【津波警報】\n'
        '発表時刻: 12:00:00\n'
        '津波警報: 千葉県九十九里・外房（3m）\n'
        '津波警報が発表されました。 沿岸部から離れてください。',
      );
    });

    test(
      'notifies active warning once per changed snapshot and then cleared',
      () {
        final tracker = WolfxTsunamiEventTracker();
        const settings = ExternalInfoSettings(
          earthquakeWarningLogLevel: 'detailed',
        );
        final notifications = <String>[];
        final processed = <Object?>[];

        void process(Map<String, Object?> payload) {
          tracker.process(
            payload,
            settings,
            now: now,
            onNotification: notifications.add,
            onDataLog: processed.add,
          );
        }

        process(tsunamiPayload());
        process(tsunamiPayload());
        expect(notifications, hasLength(1));

        final changed = tsunamiPayload()
          ..['comments'] = {'warning': '避難してください。'};
        process(changed);
        expect(notifications, hasLength(2));

        final cleared = tsunamiPayload(status: 'cleared', level: 'cleared');
        process(cleared);
        expect(notifications, hasLength(3));
        expect(notifications.last, contains('解除されました'));
        expect(processed, isNotEmpty);
      },
    );

    test('ignores untrusted active snapshots but allows cancellation after notification', () {
      final tracker = WolfxTsunamiEventTracker();
      const settings = ExternalInfoSettings();
      final notifications = <String>[];
      final warnings = <String>[];

      void process(Map<String, Object?> payload) {
        tracker.process(
          payload,
          settings,
          now: now,
          onNotification: notifications.add,
          onConnectionLog: (_, message) => warnings.add(message),
        );
      }

      process(tsunamiPayload(trusted: false));
      expect(notifications, isEmpty);
      expect(warnings.single, contains('untrusted or expired'));

      process(tsunamiPayload());
      expect(notifications, hasLength(1));
      final cancellation = tsunamiPayload(trusted: false, validUntil: null)
        ..['report'] = {
          'id': 'report-1',
          'eventIds': ['tsunami-event-1'],
          'status': 'cancelled',
        };
      process(cancellation);
      expect(notifications, hasLength(2));
      expect(notifications.last, contains('取り消されました'));
    });

    test('forecast-only snapshots require the forecast setting', () {
      final tracker = WolfxTsunamiEventTracker();
      final notifications = <String>[];
      final payload = tsunamiPayload(
        status: 'forecast_only',
        level: 'forecast',
      );

      tracker.process(
        payload,
        const ExternalInfoSettings(),
        now: now,
        onNotification: notifications.add,
      );
      expect(notifications, isEmpty);

      WolfxTsunamiEventTracker().process(
        payload,
        const ExternalInfoSettings(enableTsunamiForecastNotification: true),
        now: now,
        onNotification: notifications.add,
      );
      expect(notifications, hasLength(1));
      expect(notifications.single, contains('津波予報'));
    });
  });

  group('earthquake info', () {
    test(
      'uses the first websocket payload as baseline and notifies only diffs',
      () {
        final notifications = <String>[];
        final processor = EarthquakeInfoProcessor(
          baselineLoader: () async => earthquakeInfoPayload(),
          onNotification: notifications.add,
        );
        const settings = ExternalInfoSettings(
          enableEarthquakeInfoNotification: true,
        );

        processor.process(earthquakeInfoPayload(), settings, now: now);
        expect(notifications, isEmpty);

        processor.process(
          earthquakeInfoPayload(eventId: 'eq-2', info: '津波の心配はありません。'),
          settings,
          now: now + 1000,
        );
        expect(notifications, hasLength(1));
        expect(
          notifications.single,
          '【地震情報】\n'
          '発生時刻: 2026/01/01 12:34\n'
          '震源地: 千葉県東方沖\n'
          'M5.5 深さ30km\n'
          '最大震度: 4\n'
          '津波の心配はありません。',
        );
      },
    );

    test('does not notify below the shared intensity threshold', () {
      final notifications = <String>[];
      final processor = EarthquakeInfoProcessor(
        baselineLoader: () async => earthquakeInfoPayload(),
        onNotification: notifications.add,
      );
      const settings = ExternalInfoSettings(earthquakeWarningIntensity: '5-');

      processor.process(earthquakeInfoPayload(), settings, now: now);
      processor.process(
        earthquakeInfoPayload(eventId: 'eq-2'),
        settings,
        now: now + 1000,
      );
      expect(notifications, isEmpty);
    });

    test(
      'defers only the latest websocket payload while REST baseline is loading',
      () async {
        final completer = Completer<Object?>();
        final notifications = <String>[];
        final processor = EarthquakeInfoProcessor(
          baselineLoader: () => completer.future,
          onNotification: notifications.add,
        );
        const settings = ExternalInfoSettings(
          enableEarthquakeInfoNotification: true,
        );

        processor.initializeBaseline();
        processor.process(
          earthquakeInfoPayload(eventId: 'older'),
          settings,
          now: now,
        );
        processor.process(
          earthquakeInfoPayload(eventId: 'latest'),
          settings,
          now: now + 1000,
        );
        completer.complete(earthquakeInfoPayload(eventId: 'baseline'));
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);

        expect(notifications, hasLength(1));
        expect(notifications.single, isNot(contains('older')));
      },
    );
  });

  group('special earthquake information', () {
    test(
      'validates, baselines, formats and notifies important products only',
      () {
        final notifications = <String>[];
        final processor = SpecialEqProcessor(
          baselineLoader: () async => specialEqPayload(),
          onNotification: notifications.add,
        );
        const settings = ExternalInfoSettings();

        expect(validateWolfxSpecialEqData(specialEqPayload()), isTrue);
        processor.process(specialEqPayload(), settings, now: now);
        expect(notifications, isEmpty);

        processor.process(
          specialEqPayload(id: 'special-2', text: '更新された臨時情報です。'),
          settings,
          now: now + 1000,
        );
        expect(notifications, hasLength(1));
        expect(
          notifications.single,
          '【南海トラフ地震臨時情報（調査中）・発表】\n'
          '発表時刻: 2026/01/01 12:34\n'
          '更新された臨時情報です。\n'
          '今後の情報に注意してください。',
        );

        processor.process(
          specialEqPayload(id: 'special-3', product: 'VYSE52'),
          settings,
          now: now + 2000,
        );
        expect(notifications, hasLength(1));

        final negativeAppendix = specialEqPayload(id: 'special-4');
        (negativeAppendix['reports']! as List)
                .cast<Map<String, Object?>>()
                .first['appendix'] =
            -1;
        processor.process(negativeAppendix, settings, now: now + 3000);
        expect(notifications, hasLength(2));
      },
    );

    test('uses REST baseline without notifying existing reports', () async {
      final notifications = <String>[];
      final processor = SpecialEqProcessor(
        baselineLoader: () async => specialEqPayload(),
        onNotification: notifications.add,
      );
      const settings = ExternalInfoSettings();

      processor.initializeBaseline();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      processor.process(specialEqPayload(), settings, now: now);
      expect(notifications, isEmpty);

      processor.process(
        specialEqPayload(id: 'special-2'),
        settings,
        now: now + 1000,
      );
      expect(notifications, hasLength(1));
    });
  });
}
