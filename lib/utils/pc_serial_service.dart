import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_libserialport/flutter_libserialport.dart';

import 'usb_service.dart';

/// Serial reader for desktop (Windows/Linux/macOS).
///
/// Reads data from an ESP32 (or any USB-to-serial device) connected to the PC.
/// Mirrors the public API of [UsbService] so the dashboard can use either one.
class PcSerialService implements SerialService {
  static final PcSerialService _instance = PcSerialService._internal();
  factory PcSerialService() => _instance;
  PcSerialService._internal();

  SerialPort? _port;
  SerialPortReader? _reader;
  StreamSubscription<Uint8List>? _subscription;

  final StreamController<String> _dataController =
      StreamController<String>.broadcast();
  final StreamController<UsbStatus> _statusController =
      StreamController<UsbStatus>.broadcast();

  @override
  Stream<String> get dataStream => _dataController.stream;

  @override
  Stream<UsbStatus> get statusStream => _statusController.stream;

  UsbStatus _currentStatus = UsbStatus.disconnected;
  @override
  UsbStatus get currentStatus => _currentStatus;

  String? _portName;
  String? get portName => _portName;

  void _updateStatus(UsbStatus status) {
    _currentStatus = status;
    _statusController.add(status);
  }

  @override
  Future<void> connect() async {
    if (_currentStatus == UsbStatus.connected) return;

    _updateStatus(UsbStatus.connecting);

    final portName = _findPort();
    if (portName == null) {
      _updateStatus(UsbStatus.disconnected);
      return;
    }

    try {
      final port = SerialPort(portName);
      if (!port.openReadWrite()) {
        port.dispose();
        _updateStatus(UsbStatus.error);
        return;
      }

      port.config = SerialPortConfig()
        ..baudRate = 115200
        ..bits = 8
        ..parity = SerialPortParity.none
        ..stopBits = 1
        ..setFlowControl(SerialPortFlowControl.none);

      _port = port;
      _portName = portName;

      _reader = SerialPortReader(port);
      _subscription = _reader!.stream.listen(
        (Uint8List data) => _dataController.add(String.fromCharCodes(data)),
        onError: (_) => _handleError(),
        cancelOnError: true,
      );

      _updateStatus(UsbStatus.connected);
    } catch (_) {
      _handleError();
    }
  }

  /// Picks the most likely ESP32 port: prefers ports whose description matches
  /// common USB-to-serial chips, otherwise falls back to the first port found.
  String? _findPort() {
    final ports = SerialPort.availablePorts;
    if (ports.isEmpty) return null;

    const keywords = [
      'cp210',
      'ch340',
      'ch910',
      'silicon labs',
      'wch',
      'ftdi',
      'usb',
      'uart',
    ];

    for (final name in ports) {
      try {
        final probe = SerialPort(name);
        final desc =
            '${probe.description ?? ''} ${probe.manufacturer ?? ''}'
                .toLowerCase();
        probe.dispose();
        if (keywords.any(desc.contains)) return name;
      } catch (_) {
        // Ignore ports that cannot be probed and keep scanning.
      }
    }

    return ports.first;
  }

  void _cleanup() {
    _subscription?.cancel();
    _subscription = null;
    _reader?.close();
    _reader = null;
    _port?.close();
    _port?.dispose();
    _port = null;
    _portName = null;
  }

  void _handleError() {
    _cleanup();
    _updateStatus(UsbStatus.error);
  }

  @override
  void disconnect() {
    _cleanup();
    _updateStatus(UsbStatus.disconnected);
  }

  @override
  void dispose() {
    _cleanup();
    _dataController.close();
    _statusController.close();
  }
}
