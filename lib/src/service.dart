import 'package:flutter/material.dart' show ValueNotifier, debugPrint;
import 'package:flutter_blue_plus/flutter_blue_plus.dart' show FlutterBluePlus, BluetoothAdapterState;
import 'package:permission_handler/permission_handler.dart' show Permission, PermissionListActions, PermissionStatusGetters;
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart' show PrintBluetoothThermal;

class PrinterDevice {
  final String name;
  final String mac;
  PrinterDevice({required this.name, required this.mac});
}

class PrintJob {
  final List<int> bytes = [];
  void add(List<int> data) => bytes.addAll(data);
}

class PrinterService {
  PrinterService._() {
    initBluetoothListener();
  }
  static final PrinterService instance = PrinterService._();

  final ValueNotifier<List<PrinterDevice>> devices = ValueNotifier([]);
  final ValueNotifier<bool> isConnected = ValueNotifier(false);
  final ValueNotifier<String?> connectedMac = ValueNotifier(null);
  final ValueNotifier<bool> isScanning = ValueNotifier(false);
  final ValueNotifier<bool> isPrinting = ValueNotifier(false);
  final ValueNotifier<bool> isBluetoothOn = ValueNotifier(false);

  // Internal lock to prevent overlapping print jobs
  bool _isProcessing = false;

  Future<bool> initialize() async {
    if (!await checkPermissions()) return false;
    if (await PrintBluetoothThermal.bluetoothEnabled) {
      await refreshDevices();
    }
    return true;
  }

  Future<bool> checkPermissions() async {
    final statuses = await [Permission.bluetoothScan, Permission.bluetoothConnect, Permission.location].request();

    return statuses.values.every((s) => s.isGranted);
  }

  void initBluetoothListener() {
    FlutterBluePlus.adapterState.listen((state) {
      final enabled = state == BluetoothAdapterState.on;
      isBluetoothOn.value = enabled;
      if (enabled) {
        refreshDevices();
      } else {
        devices.value = [];
        isConnected.value = false;
      }
    });
  }

  Future<void> refreshDevices() async {
    try {
      isScanning.value = true;
      final raw = await PrintBluetoothThermal.pairedBluetooths;
      devices.value = raw.map((b) => PrinterDevice(name: b.name, mac: b.macAdress)).toList();
    } catch (e) {
      debugPrint("PrinterService.refreshDevices error: $e");
    } finally {
      isScanning.value = false;
    }
  }

  /// New Method: Executes a PrintJob
  Future<bool> sendJob(PrintJob job) async {
    if (_isProcessing) {
      debugPrint("PrinterService: Busy processing another job.");
      return false;
    }

    try {
      _isProcessing = true;
      isPrinting.value = true;
      // 1. Check connection, try to reconnect once if disconnected
      bool connected = await checkConnected();
      if (!connected) {
        connected = await reconnectLastPrinter();
      }

      if (!connected) {
        debugPrint("PrinterService: No printer connected.");
        return false;
      }
      // 2. Write bytes to hardware
      final result = await PrintBluetoothThermal.writeBytes(job.bytes);
      return result;
    } catch (e) {
      debugPrint("PrinterService.sendJob error: $e");
      return false;
    } finally {
      _isProcessing = false;
      isPrinting.value = false;
    }
  }

  Future<bool> connect(String mac) async {
    try {
      final ok = await PrintBluetoothThermal.connect(macPrinterAddress: mac);
      if (ok) {
        isConnected.value = true;
        connectedMac.value = mac;
      }
      return ok;
    } catch (e) {
      debugPrint("PrinterService.connect error: $e");
      return false;
    }
  }

  Future<void> disconnect() async {
    try {
      await PrintBluetoothThermal.disconnect;
      isConnected.value = false;
      connectedMac.value = null;
    } catch (e) {
      debugPrint("PrinterService.disconnect error: $e");
    }
  }

  Future<bool> checkConnected() async {
    try {
      final connected = await PrintBluetoothThermal.connectionStatus;
      isConnected.value = connected;
      return connected;
    } catch (_) {
      return false;
    }
  }

  Future<bool> reconnectLastPrinter() async {
    final lastMac = connectedMac.value;
    if (lastMac == null || !isBluetoothOn.value) return false;
    return await connect(lastMac);
  }
}
