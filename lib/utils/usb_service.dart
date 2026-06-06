import 'dart:async';
import 'dart:typed_data';
import 'package:usb_serial/usb_serial.dart';

enum UsbStatus { disconnected, connecting, connected, error }

abstract interface class SerialService {
  Stream<String> get dataStream;
  Stream<UsbStatus> get statusStream;
  UsbStatus get currentStatus;
  Future<void> connect();
  void disconnect();
  void dispose();
}

class UsbService implements SerialService {
  static final UsbService _instance = UsbService._internal();
  factory UsbService() => _instance;
  UsbService._internal();

  UsbPort? _port;
  StreamSubscription<Uint8List>? _subscription;
  final StreamController<String> _dataController = StreamController<String>.broadcast();
  final StreamController<UsbStatus> _statusController = StreamController<UsbStatus>.broadcast();

  @override
  Stream<String> get dataStream => _dataController.stream;
  @override
  Stream<UsbStatus> get statusStream => _statusController.stream;

  UsbStatus _currentStatus = UsbStatus.disconnected;
  @override
  UsbStatus get currentStatus => _currentStatus;

  void _updateStatus(UsbStatus status) {
    _currentStatus = status;
    _statusController.add(status);
  }

  @override
  Future<void> connect() async {
    if (_currentStatus == UsbStatus.connected) return;

    _updateStatus(UsbStatus.connecting);

    List<UsbDevice> devices = await UsbSerial.listDevices();
    if (devices.isEmpty) {
      _updateStatus(UsbStatus.disconnected);
      return;
    }

    UsbDevice device = devices.first;
    _port = await device.create();

    if (_port == null) {
      _updateStatus(UsbStatus.error);
      return;
    }

    bool openResult = await _port!.open();
    if (!openResult) {
      _updateStatus(UsbStatus.error);
      return;
    }

    await _port!.setPortParameters(
      115200,
      UsbPort.DATABITS_8,
      UsbPort.STOPBITS_1,
      UsbPort.PARITY_NONE,
    );

    _subscription = _port!.inputStream?.listen((Uint8List data) {
      String decoded = String.fromCharCodes(data);
      _dataController.add(decoded);
    });

    _updateStatus(UsbStatus.connected);

    // Listen for detachment
    UsbSerial.usbEventStream?.listen((UsbEvent event) {
      if (event.event == UsbEvent.ACTION_USB_DETACHED) {
        disconnect();
      }
    });
  }

  @override
  void disconnect() {
    _subscription?.cancel();
    _port?.close();
    _port = null;
    _updateStatus(UsbStatus.disconnected);
  }

  @override
  void dispose() {
    disconnect();
    _dataController.close();
    _statusController.close();
  }
}
