import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';

import '../models/measurement_model.dart';
import '../utils/constants.dart';
import '../utils/pc_serial_service.dart';
import '../utils/usb_service.dart';
import '../widgets/history_list.dart';
import '../widgets/result_card.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String _selectedParameter = AppConstants.parameterGlucose;
  Measurement? _currentReading;
  final List<Measurement> _historyList = [];
  final Random _random = Random();
  final SerialService _serialService =
      Platform.isAndroid ? UsbService() : PcSerialService();
  String _buffer = "";
  StreamSubscription? _usbSubscription;
  StreamSubscription? _statusSubscription;

  @override
  void initState() {
    super.initState();
    _statusSubscription = _serialService.statusStream.listen((status) {
      setState(() {});
    });

    _usbSubscription = _serialService.dataStream.listen((data) {
      _buffer += data;
      if (_buffer.contains('\n')) {
        List<String> lines = _buffer.split('\n');
        for (int i = 0; i < lines.length - 1; i++) {
          _processIncomingData(lines[i].trim());
        }
        _buffer = lines.last;
      }
    });
  }

  @override
  void dispose() {
    _usbSubscription?.cancel();
    _statusSubscription?.cancel();
    super.dispose();
  }

  void _processIncomingData(String rawValue) {
    double? value = double.tryParse(rawValue);
    if (value != null) {
      final status = AppConstants.categorizeValue(_selectedParameter, value);
      final reading = Measurement(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        timestamp: DateTime.now(),
        parameterType: _selectedParameter,
        value: value,
        categoryStatus: status,
      );

      setState(() {
        _currentReading = reading;
        _historyList.insert(0, reading);
      });
    }
  }

  void _deleteMeasurement(String id) {
    setState(() {
      _historyList.removeWhere((m) => m.id == id);
      if (_currentReading?.id == id) {
        _currentReading = null;
      }
    });
  }

  void _clearHistory() {
    setState(() {
      _historyList.clear();
      _currentReading = null;
    });
  }

  void _simulateReading() {
    double value;
    switch (_selectedParameter) {
      case AppConstants.parameterProtein:
        value = 3.0 + _random.nextInt(701) / 100.0;
        break;
      case AppConstants.parameterGlucose:
        value = (50 + _random.nextInt(101)).toDouble();
        break;
      case AppConstants.parameterSalinity:
        value = (120 + _random.nextInt(41)).toDouble();
        break;
      default:
        value = 0;
    }

    _processIncomingData(value.toString());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final usbStatus = _serialService.currentStatus;

    final displayMatchesSelection =
        _currentReading?.parameterType == _selectedParameter;

    return Scaffold(
      backgroundColor: AppConstants.clinicalBackground,
      appBar: AppBar(
        title: const Text('Medical Fluid Analyzer'),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: usbStatus == UsbStatus.connected
                ? _serialService.disconnect
                : _serialService.connect,
            icon: Icon(
              usbStatus == UsbStatus.connected
                  ? Icons.usb_rounded
                  : Icons.usb_off_rounded,
              color: usbStatus == UsbStatus.connected
                  ? Colors.green
                  : theme.colorScheme.error,
            ),
            tooltip: usbStatus == UsbStatus.connected
                ? 'Disconnect USB'
                : 'Connect USB',
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (usbStatus == UsbStatus.connecting)
                const LinearProgressIndicator(),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Parameter',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: _getStatusColor(usbStatus).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _getStatusText(usbStatus),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: _getStatusColor(usbStatus),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: AppConstants.clinicalSurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppConstants.clinicalBorder),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: _selectedParameter,
                    borderRadius: BorderRadius.circular(10),
                    items: AppConstants.parameterOptions
                        .map(
                          (p) => DropdownMenuItem<String>(
                            value: p,
                            child: Text(
                              p,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value == null) {
                        return;
                      }
                      setState(() {
                        _selectedParameter = value;
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ResultCard(
                parameterType: _selectedParameter,
                timestamp: displayMatchesSelection
                    ? _currentReading?.timestamp
                    : null,
                value: displayMatchesSelection ? _currentReading?.value : null,
                status: displayMatchesSelection
                    ? _currentReading?.categoryStatus
                    : null,
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _simulateReading,
                icon: const Icon(Icons.biotech_outlined),
                label: const Text('Simulate Reading'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  backgroundColor: AppConstants.clinicalPrimary,
                  foregroundColor: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Icon(
                      Icons.history_rounded,
                      size: 20,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'History',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppConstants.clinicalPrimary,
                      ),
                    ),
                    const Spacer(),
                    if (_historyList.isNotEmpty)
                      TextButton.icon(
                        onPressed: _clearHistory,
                        icon: const Icon(Icons.clear_all_rounded, size: 18),
                        label: const Text('Clear All'),
                        style: TextButton.styleFrom(
                          foregroundColor: theme.colorScheme.error,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: HistoryList(
                  measurements: _historyList,
                  onDelete: _deleteMeasurement,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getStatusText(UsbStatus status) {
    switch (status) {
      case UsbStatus.connected:
        return "USB CONNECTED";
      case UsbStatus.connecting:
        return "CONNECTING...";
      case UsbStatus.error:
        return "USB ERROR";
      case UsbStatus.disconnected:
      default:
        return "USB DISCONNECTED";
    }
  }

  Color _getStatusColor(UsbStatus status) {
    switch (status) {
      case UsbStatus.connected:
        return Colors.green;
      case UsbStatus.connecting:
        return Colors.orange;
      case UsbStatus.error:
        return Colors.red;
      case UsbStatus.disconnected:
      default:
        return Colors.grey;
    }
  }
}
