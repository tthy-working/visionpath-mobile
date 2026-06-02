import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/detection.dart';
import '../services/bluetooth_service.dart';
import '../services/tts_service.dart';

enum AppStatus { idle, scanning, connecting, connected, active, error }

class AppState extends ChangeNotifier {
  final BleService _ble = BleService();
  final TtsService _tts = TtsService();

  AppStatus _status = AppStatus.idle;
  String _statusMessage = 'Tap to find your VisionPath device';
  List<ScanResult> _scanResults = [];
  List<DetectedObject> _objects = [];
  double _fps = 0;
  bool _sessionActive = false;
  double _speechRate = 0.52;
  int _announcementIntervalMs = 3000;
  Timer? _announceTicker;

  AppStatus get status => _status;
  String get statusMessage => _statusMessage;
  List<ScanResult> get scanResults => _scanResults;
  List<DetectedObject> get objects => _objects;
  double get fps => _fps;
  bool get sessionActive => _sessionActive;
  bool get isConnected => _ble.isConnected;
  double get speechRate => _speechRate;

  AppState() {
    _init();
  }

  Future<void> _init() async {
    await _tts.init();
    await _loadPrefs();

    _ble.connectionStream.listen((connected) {
      if (connected) {
        _set(AppStatus.connected, 'Connected — tap Start to begin');
        HapticFeedback.heavyImpact();
        _tts.speak('Connected to VisionPath. Tap Start to begin.', interrupt: true);
      } else {
        _set(AppStatus.idle, 'Device disconnected');
        if (_sessionActive) _endSession(announce: false);
        _tts.speak('Device disconnected.', interrupt: true);
      }
      notifyListeners();
    });

    _ble.dataStream.listen((json) {
      try {
        final frame = DetectionFrame.fromJson(json);
        _objects = frame.objects;
        _fps = frame.fps;
        notifyListeners();
      } catch (_) {}
    });
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    _speechRate = prefs.getDouble('speechRate') ?? 0.52;
    _announcementIntervalMs = prefs.getInt('announceInterval') ?? 3000;
    await _tts.setSpeechRate(_speechRate);
  }

  void _set(AppStatus status, String message) {
    _status = status;
    _statusMessage = message;
    notifyListeners();
  }

  Future<void> startScan() async {
    _scanResults = [];
    _set(AppStatus.scanning, 'Scanning for VisionPath…');
    try {
      _scanResults = await _ble.scan();
      if (_scanResults.isEmpty) {
        _set(AppStatus.idle, 'No device found. Make sure the headset is on.');
      } else {
        _set(AppStatus.idle, 'Device found — tap to connect');
      }
    } catch (e) {
      _set(AppStatus.error, 'Bluetooth error: $e');
    }
    notifyListeners();
  }

  Future<void> connectToDevice(BluetoothDevice device) async {
    _set(AppStatus.connecting, 'Connecting…');
    try {
      await _ble.connect(device);
    } catch (e) {
      _set(AppStatus.error, 'Failed to connect. Try again.');
    }
  }

  Future<void> startSession() async {
    if (!_ble.isConnected) return;
    await _ble.sendCommand('START');
    _sessionActive = true;
    _set(AppStatus.active, 'Detecting…');
    HapticFeedback.mediumImpact();
    await _tts.speak('Detection started.', interrupt: true);
    _startTicker();
  }

  Future<void> stopSession() async {
    _endSession(announce: true);
  }

  void _endSession({required bool announce}) {
    _sessionActive = false;
    _objects = [];
    _fps = 0;
    _announceTicker?.cancel();
    _announceTicker = null;
    _ble.sendCommand('STOP');
    _set(AppStatus.connected, 'Session stopped — tap Start to begin');
    HapticFeedback.mediumImpact();
    if (announce) _tts.speak('Detection stopped.', interrupt: true);
    notifyListeners();
  }

  void _startTicker() {
    _announceTicker?.cancel();
    _announceTicker = Timer.periodic(
      Duration(milliseconds: _announcementIntervalMs),
      (_) => _announce(),
    );
  }

  void _announce() {
    if (_objects.isEmpty) return;
    // Gemini-sourced safety hazards always get priority
    final hazards =
        _objects.where((o) => o.source == DetectionSource.gemini).toList();
    final regular =
        _objects.where((o) => o.source == DetectionSource.yolo).take(2).toList();
    final queue = [...hazards, ...regular].take(3).toList();
    if (queue.isNotEmpty) {
      _tts.speak(queue.map((o) => o.announcement).join('. '));
    }
  }

  Future<void> setSpeechRate(double rate) async {
    _speechRate = rate;
    await _tts.setSpeechRate(rate);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('speechRate', rate);
    notifyListeners();
  }

  Future<void> disconnect() async {
    if (_sessionActive) _endSession(announce: false);
    await _ble.disconnect();
  }

  @override
  void dispose() {
    _announceTicker?.cancel();
    _ble.dispose();
    _tts.stop();
    super.dispose();
  }
}
