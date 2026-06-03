import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/detection.dart';
import '../services/bluetooth_service.dart';
import '../services/tts_service.dart';

enum AppStatus { idle, scanning, connecting, connected, active, error }

// ─── Mock detection scenarios ────────────────────────────────────────────────
// Each scenario is a list of raw JSON objects matching DetectedObject.fromJson.
// Cycles every 2.5 s to simulate a real detection stream.
const List<List<Map<String, dynamic>>> _mockScenes = [
  // 1 – Normal corridor
  [
    {'id': 1, 'label': 'person',  'conf': 0.92, 'src': 'y', 'pos': 'ahead'},
    {'id': 2, 'label': 'chair',   'conf': 0.78, 'src': 'y', 'pos': 'left'},
  ],
  // 2 – Glass door hazard (Gemini)
  [
    {'id': 3, 'label': 'glass door',  'conf': 0.88, 'src': 'g', 'pos': 'ahead'},
    {'id': 4, 'label': 'backpack',    'conf': 0.71, 'src': 'y', 'pos': 'right'},
  ],
  // 3 – Staircase hazard
  [
    {'id': 5, 'label': 'stairs',   'conf': 0.91, 'src': 'g', 'pos': 'ahead'},
    {'id': 6, 'label': 'handrail', 'conf': 0.80, 'src': 'g', 'pos': 'right'},
  ],
  // 4 – Clear path
  [],
  // 5 – Office scene
  [
    {'id': 7,  'label': 'person', 'conf': 0.95, 'src': 'y', 'pos': 'left'},
    {'id': 8,  'label': 'desk',   'conf': 0.66, 'src': 'y', 'pos': 'ahead'},
    {'id': 9,  'label': 'laptop', 'conf': 0.88, 'src': 'y', 'pos': 'right'},
  ],
  // 6 – Multiple hazards
  [
    {'id': 10, 'label': 'door',              'conf': 0.90, 'src': 'g', 'pos': 'ahead'},
    {'id': 11, 'label': 'person',            'conf': 0.87, 'src': 'y', 'pos': 'right'},
    {'id': 12, 'label': 'fire extinguisher', 'conf': 0.82, 'src': 'g', 'pos': 'left'},
  ],
  // 7 – Something very close
  [
    {'id': 13, 'label': 'table',  'conf': 0.84, 'src': 'y', 'pos': 'close'},
    {'id': 14, 'label': 'bottle', 'conf': 0.61, 'src': 'y', 'pos': 'close'},
  ],
  // 8 – Wet floor sign (Gemini)
  [
    {'id': 15, 'label': 'wet floor sign', 'conf': 0.87, 'src': 'g', 'pos': 'ahead'},
    {'id': 16, 'label': 'person',         'conf': 0.73, 'src': 'y', 'pos': 'left'},
  ],
];

// FPS values that cycle alongside scenarios for realism
const List<double> _mockFps = [14.2, 13.8, 15.1, 14.9, 13.5, 15.4, 14.0, 13.2];

// ─── AppState ────────────────────────────────────────────────────────────────

class AppState extends ChangeNotifier {
  final BleService _ble = BleService();
  final TtsService _tts = TtsService();

  AppStatus _status = AppStatus.idle;
  String _statusMessage = 'Tap to find your VisionPath device';
  List<ScanResult> _scanResults = [];
  List<DetectedObject> _objects = [];
  double _fps = 0;
  bool _sessionActive = false;
  bool _isDemoMode = false;
  double _speechRate = 0.52;
  int _announcementIntervalMs = 3000;
  Timer? _announceTicker;
  Timer? _mockTimer;
  int _mockSceneIdx = 0;

  AppStatus get status => _status;
  String get statusMessage => _statusMessage;
  List<ScanResult> get scanResults => _scanResults;
  List<DetectedObject> get objects => _objects;
  double get fps => _fps;
  bool get sessionActive => _sessionActive;
  bool get isDemoMode => _isDemoMode;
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
        if (_sessionActive && !_isDemoMode) _endSession(announce: false);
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

  // ── Real BLE session ──────────────────────────────────────────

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
    _isDemoMode = false;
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
    _isDemoMode = false;
    _objects = [];
    _fps = 0;
    _announceTicker?.cancel();
    _announceTicker = null;
    _mockTimer?.cancel();
    _mockTimer = null;
    _mockSceneIdx = 0;
    if (isConnected) {
      _ble.sendCommand('STOP');
      _set(AppStatus.connected, 'Session stopped — tap Start to begin');
    } else {
      _set(AppStatus.idle, 'Tap to find your VisionPath device');
    }
    HapticFeedback.mediumImpact();
    if (announce) _tts.speak('Detection stopped.', interrupt: true);
    notifyListeners();
  }

  // ── Demo / mock session ───────────────────────────────────────

  Future<void> startDemoSession() async {
    _isDemoMode = true;
    _sessionActive = true;
    _mockSceneIdx = 0;
    _set(AppStatus.active, 'Demo mode — simulating detections');
    HapticFeedback.mediumImpact();
    await _tts.speak('Demo mode started. Simulating detections.', interrupt: true);
    _startMockStream();
    _startTicker();
  }

  void _startMockStream() {
    _mockTimer?.cancel();
    _mockTimer = Timer.periodic(const Duration(milliseconds: 2500), (_) {
      final scene = _mockScenes[_mockSceneIdx % _mockScenes.length];
      _objects = scene.map((j) => DetectedObject.fromJson(Map<String, dynamic>.from(j))).toList();
      _fps = _mockFps[_mockSceneIdx % _mockFps.length];
      _mockSceneIdx++;
      notifyListeners();
    });
  }

  // ── Shared helpers ────────────────────────────────────────────

  void _startTicker() {
    _announceTicker?.cancel();
    _announceTicker = Timer.periodic(
      Duration(milliseconds: _announcementIntervalMs),
      (_) => _announce(),
    );
  }

  void _announce() {
    if (_objects.isEmpty) return;
    final hazards = _objects.where((o) => o.source == DetectionSource.gemini).toList();
    final regular = _objects.where((o) => o.source == DetectionSource.yolo).take(2).toList();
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
    _mockTimer?.cancel();
    _ble.dispose();
    _tts.stop();
    super.dispose();
  }
}
