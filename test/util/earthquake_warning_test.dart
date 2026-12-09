import 'package:aria/model/external_info_settings.dart';
import 'package:aria/util/earthquake_warning.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> wolfxPayload({
  String eventId = '20260101000000',
  int serial = 1,
  String maxIntensity = '4',
  bool isTraining = false,
  bool isFinal = false,
  bool isCancel = false,
  List<Object?>? warnAreas,
}) {
  return {
    'type': 'jma_eew',
    'Title': '緊急地震速報（予報）',
    'CodeType': '通常',
    'Issue': {'Source': '気象庁', 'Status': '通常'},
    'EventID': eventId,
    'Serial': serial,
    'AnnouncedTime': '2026/01/01 12:00:00',
    'OriginTime': '2026/01/01 11:59:58',
    'Hypocenter': 'テスト震源',
    'Latitude': 35.0,
    'Longitude': 139.0,
    'Magunitude': 5.5,
    'Depth': 20,
    'MaxIntensity': maxIntensity,
    'Accuracy': {'Epicenter': '1', 'Depth': '1', 'Magnitude': '1'},
    'MaxIntChange': {'String': '変化なし', 'Reason': '0'},
    'WarnArea':
        warnAreas ??
        [
          {
            'Chiiki': '東京都23区',
            'Shindo1': '4',
            'Shindo2': '3',
            'Time': '',
            'Type': '予報',
            'Arrive': true,
          },
        ],
    'isSea': false,
    'isTraining': isTraining,
    'isAssumption': false,
    'isWarn': false,
    'isFinal': isFinal,
    'isCancel': isCancel,
    'OriginalText': '',
  };
}

void main() {
  group('normalizeWolfxEarthquakeWarning', () {
    test('normalizes Wolfx jma_eew payload', () {
      final alert = normalizeWolfxEarthquakeWarning(wolfxPayload());

      expect(alert, isNotNull);
      expect(alert!.eventId, '20260101000000');
      expect(alert.serial, 1);
      expect(alert.magnitude, 5.5);
      expect(alert.warnAreas.single.arrive, '到達済');
      expect(alert.originTime, '2026/01/01 11:59:58');
    });

    test('rejects invalid required fields and ignores non-eew payload', () {
      final invalid = wolfxPayload()..remove('EventID');
      final messages = <String>[];

      expect(
        normalizeWolfxEarthquakeWarning(invalid, log: messages.add),
        isNull,
      );
      expect(messages, isNotEmpty);
      expect(normalizeWolfxEarthquakeWarning({'type': 'heartbeat'}), isNull);
    });
  });

  group('EarthquakeWarningDecider', () {
    test('notifies at threshold and suppresses duplicate reports', () {
      final decider = EarthquakeWarningDecider();
      const settings = ExternalInfoSettings(
        earthquakeWarningThrottleTimeSec: 0,
      );
      final first = normalizeWolfxEarthquakeWarning(wolfxPayload())!;
      final duplicate = normalizeWolfxEarthquakeWarning(wolfxPayload())!;

      expect(decider.consume(first, settings).notify, isTrue);
      expect(
        decider.consume(duplicate, settings).reason,
        EarthquakeWarningDecisionReason.duplicateReport,
      );
    });

    test('sends cancellation only for a previously notified event', () {
      final decider = EarthquakeWarningDecider();
      const settings = ExternalInfoSettings(
        earthquakeWarningThrottleTimeSec: 0,
      );
      final first = normalizeWolfxEarthquakeWarning(wolfxPayload())!;
      final cancellation = normalizeWolfxEarthquakeWarning(
        wolfxPayload(serial: 2, isCancel: true),
      )!;

      expect(decider.consume(first, settings).notify, isTrue);
      expect(decider.consume(cancellation, settings).notify, isTrue);

      final otherCancellation = normalizeWolfxEarthquakeWarning(
        wolfxPayload(eventId: 'other', isCancel: true),
      )!;
      expect(decider.consume(otherCancellation, settings).notify, isFalse);
    });

    test('throttles subsequent reports for the same event', () {
      final decider = EarthquakeWarningDecider();
      const settings = ExternalInfoSettings();
      final first = normalizeWolfxEarthquakeWarning(wolfxPayload())!;
      final second = normalizeWolfxEarthquakeWarning(wolfxPayload(serial: 2))!;

      expect(decider.consume(first, settings).notify, isTrue);
      expect(
        decider.consume(second, settings).reason,
        EarthquakeWarningDecisionReason.throttled,
      );
    });

    test('filters training, low intensity, report and throttle', () {
      final decider = EarthquakeWarningDecider();
      const settings = ExternalInfoSettings(
        earthquakeWarningIntensity: '5-',
        earthquakeWarningReportFilterMode: 'nth',
        earthquakeWarningReportNumber: 2,
      );
      final training = normalizeWolfxEarthquakeWarning(
        wolfxPayload(isTraining: true, maxIntensity: '7'),
      )!;
      expect(
        decider.consume(training, settings).reason,
        EarthquakeWarningDecisionReason.training,
      );

      final low = normalizeWolfxEarthquakeWarning(wolfxPayload())!;
      expect(
        decider.consume(low, settings).reason,
        EarthquakeWarningDecisionReason.belowIntensityThreshold,
      );

      final wrongReport = normalizeWolfxEarthquakeWarning(
        wolfxPayload(eventId: 'report', maxIntensity: '7'),
      )!;
      expect(
        decider.consume(wrongReport, settings).reason,
        EarthquakeWarningDecisionReason.reportFiltered,
      );
    });
  });

  group('filters and formatting', () {
    test('region filter matches warned area keywords', () {
      const settings = ExternalInfoSettings(
        enableEarthquakeWarningRegionFilter: true,
        earthquakeWarningRegionFilter: ['kanto'],
      );
      final alert = normalizeWolfxEarthquakeWarning(wolfxPayload())!;
      expect(passesEarthquakeWarningRegionFilter(alert, settings), isTrue);

      const kyushuOnly = ExternalInfoSettings(
        enableEarthquakeWarningRegionFilter: true,
        earthquakeWarningRegionFilter: ['kyushu'],
      );
      expect(passesEarthquakeWarningRegionFilter(alert, kyushuOnly), isFalse);
    });

    test('coordinate fallback is used when no warned area matched', () {
      const settings = ExternalInfoSettings(
        enableEarthquakeWarningRegionFilter: true,
        earthquakeWarningRegionFilter: ['kanto'],
      );
      final alert = normalizeWolfxEarthquakeWarning(
        wolfxPayload(warnAreas: const []),
      )!;
      expect(passesEarthquakeWarningRegionFilter(alert, settings), isTrue);
    });

    test('formats standard and cancellation messages', () {
      const settings = ExternalInfoSettings();
      final alert = normalizeWolfxEarthquakeWarning(wolfxPayload())!;
      expect(
        formatEarthquakeWarningMessage(alert, settings),
        '[Earthquake warning]\n'
        'Epicenter: テスト震源\n'
        'Approx. 20km deep M5.5\n'
        'Max. seismic intensity: 4',
      );

      final cancel = normalizeWolfxEarthquakeWarning(
        wolfxPayload(serial: 2, isCancel: true),
      )!;
      expect(
        formatEarthquakeWarningMessage(cancel, settings),
        '[Earthquake warning cancellation]\n'
        'The previous earthquake early warning has been cancelled. There may have been no actual shaking.',
      );
    });

    test('creates test alert one intensity step above threshold', () {
      const settings = ExternalInfoSettings(earthquakeWarningIntensity: '5-');
      final alert = createEarthquakeWarningTestAlert(settings);
      expect(alert.eventId, 'TEST12345');
      expect(alert.maxIntensity, '5+');
      expect(alert.isTraining, isTrue);
    });
  });
}
