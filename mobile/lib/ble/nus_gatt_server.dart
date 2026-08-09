import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:ble_peripheral_plus/ble_peripheral_plus.dart';
import 'package:buddy_mobile/ble/ndjson_codec.dart';
import 'package:buddy_mobile/ble/nus_uuids.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

typedef BytesHandler = void Function(Uint8List bytes);

/// BLE peripheral hosting Nordic UART Service for Claude Desktop.
class NusGattServer {
  final _lineBuffer = NdjsonLineBuffer();
  final _linesController = StreamController<String>.broadcast();
  final _stateController = StreamController<NusServerState>.broadcast();

  bool _initialized = false;
  bool _advertising = false;
  bool _centralConnected = false;
  bool _txSubscribed = false;
  bool _secure = false;
  int _mtu = 23;
  String _localName = 'ClaudeA1';
  String? _centralId;

  Stream<String> get lines => _linesController.stream;
  Stream<NusServerState> get states => _stateController.stream;

  bool get isAdvertising => _advertising;
  bool get isConnected => _centralConnected || _txSubscribed;
  bool get isSecure => _secure;
  int get mtu => _mtu;
  String get localName => _localName;

  NusServerState get currentState => NusServerState(
        advertising: _advertising,
        connected: isConnected,
        secure: _secure,
        mtu: _mtu,
        localName: _localName,
        centralId: _centralId,
      );

  Future<bool> ensurePermissions() async {
    if (Platform.isAndroid) {
      final perms = <Permission>[
        Permission.bluetoothAdvertise,
        Permission.bluetoothConnect,
        Permission.bluetoothScan,
      ];
      final statuses = await perms.request();
      return statuses.values.every(
        (s) => s.isGranted || s.isLimited || s.isProvisional,
      );
    }
    // iOS prompts via CoreBluetooth usage description.
    return true;
  }

  Future<void> initialize() async {
    if (_initialized) return;
    await BlePeripheral.initialize();
    final supported = await BlePeripheral.isSupported();
    if (!supported) {
      throw StateError('BLE peripheral mode is not supported on this device');
    }

    BlePeripheral.setAdvertisingStatusUpdateCallback((advertising, error) {
      _advertising = advertising;
      _emit();
      if (error != null && error.isNotEmpty) {
        debugPrint('Advertising error: $error');
      }
    });

    BlePeripheral.setBleStateChangeCallback((state) {
      debugPrint('BLE state: $state');
    });

    BlePeripheral.setCharacteristicSubscriptionChangeCallback(
      (deviceId, characteristicId, isSubscribed, name) {
        if (_eqUuid(characteristicId, NusUuids.tx)) {
          _txSubscribed = isSubscribed;
          _centralId = deviceId;
          if (isSubscribed) {
            _centralConnected = true;
          }
          _emit();
        }
      },
    );

    if (Platform.isAndroid) {
      BlePeripheral.setConnectionStateChangeCallback((deviceId, connected) {
        _centralConnected = connected;
        _centralId = deviceId;
        if (!connected) {
          _txSubscribed = false;
          _secure = false;
          _lineBuffer.clear();
        }
        _emit();
      });
      BlePeripheral.setBondStateChangeCallback((deviceId, bondState) {
        // BondState is typically an enum/string from plugin.
        final s = bondState.toString().toLowerCase();
        _secure = s.contains('bonded') || s.contains('bonding');
        if (s.contains('none') || s.contains('unbond')) {
          _secure = false;
        }
        _emit();
      });
      BlePeripheral.setMtuChangeCallback((deviceId, mtu) {
        _mtu = mtu;
        _emit();
      });
    }

    BlePeripheral.setWriteRequestCallback(
      (deviceId, characteristicId, offset, value) {
        if (!_eqUuid(characteristicId, NusUuids.rx)) {
          return WriteRequestResult(status: 0);
        }
        if (value == null || value.isEmpty) {
          return WriteRequestResult(status: 0);
        }
        _centralId = deviceId;
        _centralConnected = true;
        final bytes = Uint8List.fromList(value);
        for (final line in _lineBuffer.feed(bytes)) {
          if (line.startsWith('{')) {
            _linesController.add(line);
          }
        }
        _emit();
        return WriteRequestResult(status: 0);
      },
    );

    _initialized = true;
  }

  Future<void> start({String? suffix}) async {
    await initialize();
    _localName = _buildLocalName(suffix);
    await BlePeripheral.clearServices();

    final completer = Completer<void>();
    BlePeripheral.setServiceAddedCallback((serviceId, error) {
      if (error != null && error.isNotEmpty) {
        if (!completer.isCompleted) {
          completer.completeError(StateError(error));
        }
        return;
      }
      if (_eqUuid(serviceId, NusUuids.service) && !completer.isCompleted) {
        completer.complete();
      }
    });

    await BlePeripheral.addService(
      BleService(
        uuid: NusUuids.service,
        primary: true,
        characteristics: [
          BleCharacteristic(
            uuid: NusUuids.rx,
            properties: [
              CharacteristicProperties.write.index,
              CharacteristicProperties.writeWithoutResponse.index,
            ],
            permissions: [
              AttributePermissions.writeable.index,
              // Best-effort encryption requirement; OS may ignore on iOS.
              AttributePermissions.writeEncryptionRequired.index,
            ],
            value: null,
          ),
          BleCharacteristic(
            uuid: NusUuids.tx,
            properties: [
              CharacteristicProperties.notify.index,
              CharacteristicProperties.read.index,
            ],
            permissions: [
              AttributePermissions.readable.index,
              AttributePermissions.readEncryptionRequired.index,
            ],
            value: Uint8List(0),
          ),
        ],
      ),
    );

    await completer.future.timeout(const Duration(seconds: 5));

    await BlePeripheral.startAdvertising(
      services: [NusUuids.service],
      localName: _localName,
      requireBonding: Platform.isAndroid,
    );
    _advertising = true;
    _emit();
  }

  Future<void> stop() async {
    try {
      await BlePeripheral.stopAdvertising();
    } catch (_) {}
    _advertising = false;
    _centralConnected = false;
    _txSubscribed = false;
    _lineBuffer.clear();
    _emit();
  }

  Future<void> sendJson(Map<String, dynamic> object) async {
    final payload = encodeNdjsonLine(object);
    final chunks = chunkForMtu(payload, _mtu);
    for (final chunk in chunks) {
      await BlePeripheral.updateCharacteristic(
        characteristicId: NusUuids.tx,
        value: chunk,
        deviceId: _centralId,
      );
      // Small yield so the radio can flush.
      await Future<void>.delayed(const Duration(milliseconds: 8));
    }
  }

  /// Best-effort unpair. On iOS bonds must be forgotten in system Settings.
  Future<bool> clearBonds() async {
    _secure = false;
    _emit();
    // Plugin has no portable clear-bonds API; restart advertising fresh.
    if (_advertising) {
      await stop();
      await start(suffix: _suffixFromName(_localName));
    }
    return !Platform.isIOS;
  }

  void markSecure(bool value) {
    _secure = value;
    _emit();
  }

  String _buildLocalName(String? suffix) {
    final s = (suffix == null || suffix.isEmpty)
        ? _randomSuffix()
        : suffix.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final short = s.length >= 2 ? s.substring(0, 2) : s.padRight(2, 'X');
    // Android advert packet limit when including service UUIDs: <= 8 chars.
    final name = 'Claude$short';
    return name.substring(0, name.length.clamp(0, 8));
  }

  String _randomSuffix() {
    final r = Random.secure();
    const hex = '0123456789ABCDEF';
    return List.generate(2, (_) => hex[r.nextInt(hex.length)]).join();
  }

  String _suffixFromName(String name) {
    if (name.length <= 6) return 'A1';
    return name.substring(6);
  }

  bool _eqUuid(String a, String b) =>
      a.toLowerCase().replaceAll('-', '') ==
      b.toLowerCase().replaceAll('-', '');

  void _emit() {
    if (!_stateController.isClosed) {
      _stateController.add(currentState);
    }
  }

  Future<void> dispose() async {
    await stop();
    await _linesController.close();
    await _stateController.close();
  }
}

class NusServerState {
  const NusServerState({
    required this.advertising,
    required this.connected,
    required this.secure,
    required this.mtu,
    required this.localName,
    this.centralId,
  });

  final bool advertising;
  final bool connected;
  final bool secure;
  final int mtu;
  final String localName;
  final String? centralId;
}
