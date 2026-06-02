import 'dart:async';
import 'dart:convert';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

// UUIDs must match the Pi-side bluetooth_server.py
const String kServiceUuid = '12345678-1234-1234-1234-123456789abc';
const String kDetectionCharUuid = '12345678-1234-1234-1234-123456789abd';
const String kCommandCharUuid = '12345678-1234-1234-1234-123456789abe';
const String kDeviceName = 'VisionPath';

class BleService {
  BluetoothDevice? _device;
  BluetoothCharacteristic? _detectionChar;
  BluetoothCharacteristic? _commandChar;
  StreamSubscription<BluetoothConnectionState>? _connSub;
  StreamSubscription<List<int>>? _notifySub;

  final _connectionCtrl = StreamController<bool>.broadcast();
  final _dataCtrl = StreamController<Map<String, dynamic>>.broadcast();

  Stream<bool> get connectionStream => _connectionCtrl.stream;
  Stream<Map<String, dynamic>> get dataStream => _dataCtrl.stream;

  bool get isConnected =>
      _device != null &&
      _device!.isConnected;

  Future<List<ScanResult>> scan({
    Duration timeout = const Duration(seconds: 12),
  }) async {
    if (!await FlutterBluePlus.isSupported) {
      throw Exception('Bluetooth not supported on this device.');
    }

    final results = <ScanResult>[];
    final completer = Completer<List<ScanResult>>();

    final sub = FlutterBluePlus.scanResults.listen((list) {
      for (final r in list) {
        if (r.device.platformName == kDeviceName &&
            !results.any((e) => e.device.remoteId == r.device.remoteId)) {
          results.add(r);
        }
      }
    });

    await FlutterBluePlus.startScan(
      timeout: timeout,
      withNames: [kDeviceName],
    );

    await FlutterBluePlus.isScanning
        .where((scanning) => !scanning)
        .first
        .timeout(timeout + const Duration(seconds: 2));

    await sub.cancel();
    return results;
  }

  Future<void> stopScan() async {
    await FlutterBluePlus.stopScan();
  }

  Future<void> connect(BluetoothDevice device) async {
    _device = device;

    await device.connect(timeout: const Duration(seconds: 15));

    _connSub = device.connectionState.listen((state) {
      final connected = state == BluetoothConnectionState.connected;
      _connectionCtrl.add(connected);
      if (!connected) _resetCharacteristics();
    });

    await _discoverCharacteristics(device);
    _connectionCtrl.add(true);
  }

  Future<void> _discoverCharacteristics(BluetoothDevice device) async {
    final services = await device.discoverServices();
    for (final svc in services) {
      if (svc.uuid.toString().toLowerCase() == kServiceUuid.toLowerCase()) {
        for (final char in svc.characteristics) {
          final uuid = char.uuid.toString().toLowerCase();
          if (uuid == kDetectionCharUuid.toLowerCase()) {
            _detectionChar = char;
            await char.setNotifyValue(true);
            _notifySub = char.onValueReceived.listen(_onData);
          }
          if (uuid == kCommandCharUuid.toLowerCase()) {
            _commandChar = char;
          }
        }
      }
    }
  }

  void _onData(List<int> bytes) {
    try {
      final json = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      _dataCtrl.add(json);
    } catch (_) {}
  }

  void _resetCharacteristics() {
    _notifySub?.cancel();
    _notifySub = null;
    _detectionChar = null;
    _commandChar = null;
    _device = null;
  }

  Future<void> sendCommand(String command) async {
    if (_commandChar == null) return;
    await _commandChar!.write(utf8.encode(command), withoutResponse: false);
  }

  Future<void> disconnect() async {
    await _device?.disconnect();
    _resetCharacteristics();
    _connectionCtrl.add(false);
  }

  void dispose() {
    _connSub?.cancel();
    _notifySub?.cancel();
    _connectionCtrl.close();
    _dataCtrl.close();
  }
}
