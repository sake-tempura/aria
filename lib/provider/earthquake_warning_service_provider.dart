import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../i18n/strings.g.dart';
import '../model/external_info_settings.dart';
import '../util/earthquake_additional_feeds.dart';
import '../util/earthquake_warning.dart';
import 'external_info_settings_notifier_provider.dart';

const earthquakeWarningMaxReconnectAttempts = 5;
const earthquakeWarningReconnectBaseDelay = Duration(seconds: 5);
const earthquakeWarningReconnectMaxDelay = Duration(seconds: 60);
const earthquakeWarningSuspendDuration = Duration(hours: 1);
const earthquakeWarningNotifyCooldown = Duration(seconds: 60);
const earthquakeWarningHeartbeatInterval = Duration(seconds: 60);
const earthquakeWarningHeartbeatTimeout = Duration(seconds: 120);
const earthquakeWarningHeartbeatProbeTimeout = Duration(seconds: 10);
const earthquakeWarningMaxLogEntries = 100;

enum EarthquakeWarningConnectionStatus {
  disabled,
  connecting,
  connected,
  reconnecting,
  suspended,
}

class const EarthquakeWarningConnectionSnapshot({
  required final EarthquakeWarningConnectionStatus status,
  final DateTime? lastConnectedAt,
  final String? lastError,
  final int reconnectAttempt = 0,
});

class const EarthquakeWarningConnectionLogEntry({
  required final String type,
  required final DateTime timestamp,
  required final String message,
});

class const EarthquakeWarningDataLogEntry({
  required final String type,
  required final DateTime timestamp,
  required final Object? data,
});

class const EarthquakeWarningDelivery({
  required final String message,
  required final Duration duration,
  required final bool isTest,
  final String? ttsMessage,
});

class EarthquakeWarningService with WidgetsBindingObserver {
  new() {
    _earthquakeInfoProcessor = EarthquakeInfoProcessor(
      baselineLoader: () => _fetchJson('https://api.wolfx.jp/jma_eqlist.json'),
      settingsGetter: () => _settings,
      onConnectionLog: _addConnectionLog,
      onDataLog: (data) => _addDataLog('processed', data),
      onNotification: _deliverAdditionalFeedNotification,
    );
    _specialEqProcessor = SpecialEqProcessor(
      baselineLoader: () =>
          _fetchJson('https://api.wolfx.jp/jma_special_eq.json'),
      settingsGetter: () => _settings,
      onConnectionLog: _addConnectionLog,
      onDataLog: (data) => _addDataLog('processed', data),
      onNotification: _deliverAdditionalFeedNotification,
    );
  }

  void initialize() {
    WidgetsBinding.instance.addObserver(this);
  }

  final _decider = EarthquakeWarningDecider();
  final _tsunamiTracker = WolfxTsunamiEventTracker();
  final _dio = Dio();
  late final EarthquakeInfoProcessor _earthquakeInfoProcessor;
  late final SpecialEqProcessor _specialEqProcessor;
  Object? _latestTsunamiPayload;
  final _deliveriesController =
      StreamController<EarthquakeWarningDelivery>.broadcast();
  final _random = Random();
  final connectionState = ValueNotifier<EarthquakeWarningConnectionSnapshot>(
    const EarthquakeWarningConnectionSnapshot(
      status: EarthquakeWarningConnectionStatus.disabled,
    ),
  );
  final connectionLogs =
      ValueNotifier<List<EarthquakeWarningConnectionLogEntry>>(const []);
  final dataLogs = ValueNotifier<List<EarthquakeWarningDataLogEntry>>(const []);

  WebSocketChannel? _socket;
  // ignore: cancel_subscriptions
  StreamSubscription<Object?>? _subscription;
  Timer? _reconnectTimer;
  Timer? _suspendTimer;
  Timer? _heartbeatTimer;
  Timer? _heartbeatProbeTimer;
  ExternalInfoSettings _settings = const ExternalInfoSettings();
  DateTime? _lastMessageAt;
  DateTime? _lastConnectionNotificationAt;
  FlutterTts? _tts;
  int _generation = 0;
  int _reconnectAttempt = 0;
  bool _disposed = false;
  bool _heartbeatProbeRetried = false;

  Stream<EarthquakeWarningDelivery> get deliveries =>
      _deliveriesController.stream;

  void updateSettings(ExternalInfoSettings settings) {
    final wasEnabled = _settings.enableEarthquakeWarning;
    _settings = settings;
    if (_disposed) return;
    if (!settings.enableEarthquakeWarning) {
      _closeSocket(clearLatestTsunami: true);
      _cancelTimers();
      _setState(
        const EarthquakeWarningConnectionSnapshot(
          status: EarthquakeWarningConnectionStatus.disabled,
        ),
      );
      return;
    }
    _initializeEnabledBaselines();
    final latestTsunamiPayload = _latestTsunamiPayload;
    if (settings.enableTsunamiWarning && latestTsunamiPayload != null) {
      _processTsunamiPayload(latestTsunamiPayload);
    }
    final status = connectionState.value.status;
    if (!wasEnabled ||
        (_socket == null &&
            status != EarthquakeWarningConnectionStatus.connecting &&
            status != EarthquakeWarningConnectionStatus.reconnecting &&
            status != EarthquakeWarningConnectionStatus.suspended)) {
      unawaited(_connect());
    }
  }

  Future<Object?> _fetchJson(String url) async {
    final response = await _dio.get<Object?>(url);
    return response.data;
  }

  void _initializeEnabledBaselines() {
    if (_settings.enableEarthquakeInfoNotification) {
      _earthquakeInfoProcessor.initializeBaseline();
    }
    if (_settings.enableSpecialEqNotification) {
      _specialEqProcessor.initializeBaseline();
    }
  }

  void _deliverAdditionalFeedNotification(String message) {
    _deliver(
      EarthquakeWarningDelivery(
        message: message,
        duration: Duration(
          milliseconds: _settings.earthquakeWarningToastDurationMs == 0
              ? 10000
              : _settings.earthquakeWarningToastDurationMs,
        ),
        isTest: false,
      ),
    );
  }

  void _processTsunamiPayload(Object? payload) {
    _tsunamiTracker.process(
      payload,
      _settings,
      onConnectionLog: _addConnectionLog,
      onDataLog: (data) => _addDataLog('processed', data),
      onNotification: _deliverAdditionalFeedNotification,
    );
  }

  Future<void> testNotification() async {
    final alert = createEarthquakeWarningTestAlert(_settings);
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (_disposed) return;
    if (_settings.earthquakeWarningLogLevel != 'none') {
      _addDataLog('received', {'isTest': true, 'eventId': alert.eventId});
    }
    _deliver(
      EarthquakeWarningDelivery(
        message: '[テスト] ${formatEarthquakeWarningMessage(alert, _settings)}',
        ttsMessage: 'テスト、${formatEarthquakeWarningMessage(alert, _settings)}',
        duration: Duration(
          milliseconds: _settings.earthquakeWarningToastDurationMs == 0
              ? 10000
              : _settings.earthquakeWarningToastDurationMs,
        ),
        isTest: true,
      ),
    );
  }

  Future<void> _connect() async {
    if (_disposed || !_settings.enableEarthquakeWarning) return;
    if (_socket != null ||
        connectionState.value.status ==
            EarthquakeWarningConnectionStatus.connecting) {
      return;
    }
    _cancelReconnectTimers();
    final generation = ++_generation;
    _setState(
      EarthquakeWarningConnectionSnapshot(
        status: _reconnectAttempt == 0
            ? EarthquakeWarningConnectionStatus.connecting
            : EarthquakeWarningConnectionStatus.reconnecting,
        reconnectAttempt: _reconnectAttempt,
      ),
    );
    _addConnectionLog('info', t.aria.earthquakeWarningReconnecting);

    WebSocketChannel socket;
    try {
      socket = IOWebSocketChannel.connect(
        Uri.parse(wolfxAggregateWebSocketUrl),
        pingInterval: const Duration(minutes: 1),
        connectTimeout: const Duration(seconds: 20),
      );
      _socket = socket;
      _subscription = socket.stream.listen(
        (event) {
          if (generation == _generation) _handleMessage(event);
        },
        onError: (Object error) {
          if (generation == _generation) _handleSocketError(error);
        },
        onDone: () {
          if (generation == _generation) _handleSocketDone();
        },
        cancelOnError: false,
      );
      if (socket is IOWebSocketChannel) {
        await socket.ready.timeout(const Duration(seconds: 20));
      }
      if (_disposed || generation != _generation) {
        await socket.sink.close();
        return;
      }
      _reconnectAttempt = 0;
      _lastMessageAt = DateTime.now();
      _setState(
        EarthquakeWarningConnectionSnapshot(
          status: EarthquakeWarningConnectionStatus.connected,
          lastConnectedAt: DateTime.now(),
        ),
      );
      _lastConnectionNotificationAt = null;
      _addConnectionLog('info', t.aria.earthquakeWarningConnected);
      _notifyConnectionState(t.aria.earthquakeWarningConnected);
      _initializeEnabledBaselines();
      _startHeartbeat();
    } catch (error) {
      if (generation == _generation) {
        _addConnectionLog(
          'error',
          '${t.aria.earthquakeWarningConnectionError}: $error',
        );
        _scheduleReconnect(error.toString());
      }
    }
  }

  void _handleMessage(Object? event) {
    _lastMessageAt = DateTime.now();
    _heartbeatProbeTimer?.cancel();
    _heartbeatProbeTimer = null;
    _heartbeatProbeRetried = false;

    Object? decoded;
    if (event is String) {
      try {
        decoded = jsonDecode(event);
      } catch (_) {
        _addDataLog('error', event);
        return;
      }
    } else {
      decoded = event;
    }
    if (decoded is! Map) return;
    final map = decoded.cast<Object?, Object?>();
    final type = map['type'];
    if (type == 'heartbeat') {
      try {
        _socket?.sink.add('ping');
      } catch (_) {}
      return;
    }
    if (type == 'pong') return;
    _addDataLog('received', {
      'source': type is String ? type : 'all_eew',
      'payload': decoded,
    });

    if (type == 'jma_tsunami') {
      if (!validateWolfxTsunamiData(decoded)) {
        if (_settings.enableTsunamiWarning) {
          _addConnectionLog('error', '[jma_tsunami] Invalid tsunami payload');
        }
        return;
      }
      _latestTsunamiPayload = decoded;
      if (_settings.enableTsunamiWarning) _processTsunamiPayload(decoded);
      return;
    }
    if (type == 'jma_eqlist') {
      if (_settings.enableEarthquakeInfoNotification) {
        _earthquakeInfoProcessor.process(decoded, _settings);
      }
      return;
    }
    if (type == 'jma_special_eq') {
      if (_settings.enableSpecialEqNotification) {
        _specialEqProcessor.process(decoded, _settings);
      }
      return;
    }
    if (type != 'jma_eew') return;

    final alert = normalizeWolfxEarthquakeWarning(
      decoded,
      log: (message) => _addConnectionLog('error', message),
    );
    if (alert == null) return;
    final decision = _decider.consume(alert, _settings);
    _addDataLog('processed', {
      'decision': decision.reason.name,
      'data': decoded,
    });
    if (!decision.notify) return;
    _deliver(
      EarthquakeWarningDelivery(
        message: formatEarthquakeWarningMessage(alert, _settings),
        duration: Duration(
          milliseconds: _settings.earthquakeWarningToastDurationMs == 0
              ? 10000
              : _settings.earthquakeWarningToastDurationMs,
        ),
        isTest: false,
      ),
    );
  }

  void _handleSocketError(Object error) {
    _addConnectionLog(
      'error',
      '${t.aria.earthquakeWarningConnectionError}: $error',
    );
    _scheduleReconnect(error.toString());
  }

  void _handleSocketDone() {
    if (!_settings.enableEarthquakeWarning || _disposed) return;
    _addConnectionLog('warning', t.aria.earthquakeWarningDisconnected);
    _scheduleReconnect(t.aria.earthquakeWarningDisconnected);
  }

  void _scheduleReconnect(String error) {
    _closeSocket();
    if (!_settings.enableEarthquakeWarning || _disposed) return;
    _reconnectAttempt++;
    if (_reconnectAttempt > earthquakeWarningMaxReconnectAttempts) {
      _setState(
        EarthquakeWarningConnectionSnapshot(
          status: EarthquakeWarningConnectionStatus.suspended,
          lastError: error,
          reconnectAttempt: _reconnectAttempt,
        ),
      );
      _addConnectionLog('error', t.aria.earthquakeWarningSuspended);
      _notifyConnectionState(t.aria.earthquakeWarningSuspended);
      _suspendTimer?.cancel();
      _suspendTimer = Timer(earthquakeWarningSuspendDuration, () {
        _reconnectAttempt = 0;
        unawaited(_connect());
      });
      return;
    }
    final exponent = min(_reconnectAttempt - 1, 4);
    final baseMs = min(
      earthquakeWarningReconnectBaseDelay.inMilliseconds * pow(2, exponent),
      earthquakeWarningReconnectMaxDelay.inMilliseconds.toDouble(),
    ).toInt();
    final jitter = (baseMs * 0.2 * (_random.nextDouble() - 0.5)).round();
    final delay = Duration(milliseconds: max(1000, baseMs + jitter));
    _setState(
      EarthquakeWarningConnectionSnapshot(
        status: EarthquakeWarningConnectionStatus.reconnecting,
        lastError: error,
        reconnectAttempt: _reconnectAttempt,
      ),
    );
    _notifyConnectionState(t.aria.earthquakeWarningReconnecting);
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(delay, () => unawaited(_connect()));
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(earthquakeWarningHeartbeatInterval, (_) {
      final lastMessageAt = _lastMessageAt;
      if (!_settings.enableEarthquakeWarning || lastMessageAt == null) return;
      if (DateTime.now().difference(lastMessageAt) <
          earthquakeWarningHeartbeatTimeout) {
        return;
      }
      _startHeartbeatProbe('heartbeat timeout');
    });
  }

  bool _sendPing() {
    if (_socket == null) return false;
    try {
      _socket?.sink.add('ping');
      return true;
    } catch (_) {
      return false;
    }
  }

  void _startHeartbeatProbe(String reason) {
    if (_heartbeatProbeTimer != null || !_sendPing()) return;
    _addConnectionLog('info', 'Probing WebSocket liveness after $reason');
    _heartbeatProbeTimer = Timer(earthquakeWarningHeartbeatProbeTimeout, () {
      _heartbeatProbeTimer = null;
      if (_socket == null) return;
      if (!_heartbeatProbeRetried) {
        _heartbeatProbeRetried = true;
        _addConnectionLog('info', 'Heartbeat probe unanswered; retrying probe');
        _startHeartbeatProbe('unanswered probe');
        return;
      }
      _heartbeatProbeRetried = false;
      _addConnectionLog('warning', 'Heartbeat probe timed out; reconnecting');
      _scheduleReconnect(t.aria.earthquakeWarningDisconnected);
    });
  }

  void probeConnection() {
    final lastMessageAt = _lastMessageAt;
    if (!_settings.enableEarthquakeWarning ||
        _socket == null ||
        lastMessageAt == null) {
      return;
    }
    if (DateTime.now().difference(lastMessageAt) <=
        earthquakeWarningHeartbeatTimeout) {
      return;
    }
    _lastMessageAt = DateTime.now();
    _heartbeatProbeTimer?.cancel();
    _heartbeatProbeTimer = null;
    _heartbeatProbeRetried = false;
    _startHeartbeatProbe('app resume');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      probeConnection();
    }
  }

  void _deliver(EarthquakeWarningDelivery delivery) {
    _deliveriesController.add(delivery);
    if (_settings.enableEarthquakeWarningTts) {
      unawaited(_speak(delivery.ttsMessage ?? delivery.message));
    }
  }

  Future<void> _speak(String message) async {
    if (defaultTargetPlatform == TargetPlatform.linux) return;
    try {
      final tts = _tts ??= FlutterTts();
      await tts.stop();
      await tts.setLanguage('ja-JP');
      await tts.setPitch(0.9);
      await tts.setSpeechRate(
        _settings.earthquakeWarningTtsRate.clamp(0.1, 10.0),
      );
      final voice = _settings.earthquakeWarningTtsVoice;
      if (voice != null && voice.isNotEmpty) {
        await tts.setVoice({'name': voice});
      }
      await tts.speak(message.replaceAll('\n', '、'));
    } catch (_) {}
  }

  void _notifyConnectionState(String message) {
    if (!_settings.earthquakeWarningConnectionNotify) return;
    final now = DateTime.now();
    final last = _lastConnectionNotificationAt;
    if (last != null &&
        now.difference(last) < earthquakeWarningNotifyCooldown) {
      return;
    }
    _lastConnectionNotificationAt = now;
    _deliveriesController.add(
      EarthquakeWarningDelivery(
        message: message,
        duration: const Duration(seconds: 4),
        isTest: false,
      ),
    );
  }

  void _setState(EarthquakeWarningConnectionSnapshot snapshot) {
    if (!_disposed) connectionState.value = snapshot;
  }

  void _addConnectionLog(String type, String message) {
    final level = _settings.earthquakeWarningLogLevel;
    if (level == 'none' || (level == 'basic' && type != 'error')) return;
    final entries = [
      EarthquakeWarningConnectionLogEntry(
        type: type,
        timestamp: DateTime.now(),
        message: message,
      ),
      ...connectionLogs.value,
    ];
    connectionLogs.value = entries
        .take(earthquakeWarningMaxLogEntries)
        .toList();
  }

  void _addDataLog(String type, Object? data) {
    if (_settings.earthquakeWarningLogLevel != 'detailed') return;
    final entries = [
      EarthquakeWarningDataLogEntry(
        type: type,
        timestamp: DateTime.now(),
        data: data,
      ),
      ...dataLogs.value,
    ];
    dataLogs.value = entries.take(earthquakeWarningMaxLogEntries).toList();
  }

  void clearLogs() {
    connectionLogs.value = const [];
    dataLogs.value = const [];
    _addConnectionLog('info', 'Logs cleared');
  }

  void _closeSocket({bool clearLatestTsunami = false}) {
    _generation++;
    if (clearLatestTsunami) _latestTsunamiPayload = null;
    final subscription = _subscription;
    final socket = _socket;
    _subscription = null;
    _socket = null;
    unawaited(subscription?.cancel() ?? Future<void>.value());
    unawaited(socket?.sink.close() ?? Future<void>.value());
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _heartbeatProbeTimer?.cancel();
    _heartbeatProbeTimer = null;
  }

  void _cancelReconnectTimers() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _suspendTimer?.cancel();
    _suspendTimer = null;
  }

  void _cancelTimers() {
    _cancelReconnectTimers();
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _heartbeatProbeTimer?.cancel();
    _heartbeatProbeTimer = null;
  }

  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _closeSocket(clearLatestTsunami: true);
    _cancelTimers();
    unawaited(_deliveriesController.close());
    connectionState.dispose();
    connectionLogs.dispose();
    dataLogs.dispose();
    _dio.close();
  }
}

final earthquakeWarningServiceProvider = Provider<EarthquakeWarningService>((
  ref,
) {
  final service = EarthquakeWarningService()..initialize();
  ref.onDispose(service.dispose);
  ref.listen(externalInfoSettingsNotifierProvider, (_, settings) {
    service.updateSettings(settings);
  });
  service.updateSettings(ref.read(externalInfoSettingsNotifierProvider));
  return service;
});
