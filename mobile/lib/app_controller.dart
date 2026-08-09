import 'dart:async';

import 'package:battery_plus/battery_plus.dart';
import 'package:buddy_mobile/ble/foreground_ble.dart';
import 'package:buddy_mobile/ble/nus_gatt_server.dart';
import 'package:buddy_mobile/character/character_store.dart';
import 'package:buddy_mobile/protocol/models.dart';
import 'package:buddy_mobile/protocol/protocol_handler.dart';
import 'package:buddy_mobile/state/mood_engine.dart';
import 'package:buddy_mobile/state/session_store.dart';
import 'package:buddy_mobile/state/stats_store.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppController extends ChangeNotifier {
  AppController();

  final session = SessionStore();
  final ble = NusGattServer();
  final startedAt = DateTime.now();

  late SharedPreferences prefs;
  late StatsStore stats;
  late CharacterStore characters;
  late ProtocolHandler protocol;

  StreamSubscription<String>? _lineSub;
  StreamSubscription<NusServerState>? _stateSub;
  bool ready = false;
  String? initError;

  Future<void> init() async {
    try {
      prefs = await SharedPreferences.getInstance();
      stats = StatsStore(prefs);
      characters = CharacterStore(prefs);
      await stats.load();
      await characters.load();

      final deviceName = prefs.getString('device_name') ?? 'Clawd';
      final ownerName = prefs.getString('owner_name') ?? '';
      final suffix = prefs.getString('name_suffix') ?? '';
      session.updateMeta(
        deviceName: deviceName,
        ownerName: ownerName,
        localName: suffix.isEmpty ? 'Claude??' : 'Claude$suffix',
      );

      protocol = ProtocolHandler(
        session: session,
        stats: stats,
        characters: characters,
        prefs: prefs,
        send: ble.sendJson,
        batteryProvider: _battery,
        secureProvider: () => ble.isSecure,
        onUnpair: ble.clearBonds,
        startedAt: startedAt,
      );

      ForegroundBle.init();
      await ble.initialize();

      _lineSub = ble.lines.listen(protocol.handleLine);
      _stateSub = ble.states.listen((s) {
        session.setAdvertising(s.advertising);
        session.setCentralConnected(s.connected);
        session.setSecure(s.secure);
        session.updateMeta(localName: s.localName);
        notifyListeners();
      });

      session.addListener(notifyListeners);
      ready = true;
      notifyListeners();
    } catch (e) {
      initError = e.toString();
      notifyListeners();
    }
  }

  Future<void> startAdvertising() async {
    session.setError(null);
    final ok = await ble.ensurePermissions();
    if (!ok) {
      session.setError('Bluetooth permissions are required');
      return;
    }
    try {
      final suffix = prefs.getString('name_suffix');
      await ble.start(suffix: suffix);
      await prefs.setString('name_suffix', ble.localName.replaceFirst('Claude', ''));
      session.updateMeta(localName: ble.localName);
      await ForegroundBle.start(localName: ble.localName);
    } catch (e) {
      session.setError(e.toString());
    }
  }

  Future<void> stopAdvertising() async {
    await ble.stop();
    await ForegroundBle.stop();
  }

  Future<void> setDemoMode(bool on) async {
    session.setDemoMode(on);
  }

  Future<void> setNameSuffix(String suffix) async {
    final clean = suffix.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final two = clean.isEmpty
        ? ''
        : (clean.length >= 2 ? clean.substring(0, 2) : clean);
    await prefs.setString('name_suffix', two);
    if (session.snapshot.advertising) {
      await stopAdvertising();
      await startAdvertising();
    } else {
      session.updateMeta(localName: two.isEmpty ? 'Claude??' : 'Claude$two');
    }
  }

  Future<void> approve() async {
    final prompt = session.snapshot.prompt;
    if (prompt == null) return;
    final since = session.promptSince ?? DateTime.now();
    await protocol.sendPermission(id: prompt.id, decision: 'once');
    final fast = DateTime.now().difference(since) < const Duration(seconds: 5);
    await stats.recordApproval(fast: fast);
    session.clearPrompt();
    if (fast) {
      session.triggerOneShot(BuddyMood.heart, const Duration(seconds: 2));
    }
  }

  Future<void> deny() async {
    final prompt = session.snapshot.prompt;
    if (prompt == null) return;
    await protocol.sendPermission(id: prompt.id, decision: 'deny');
    await stats.recordDenial();
    session.clearPrompt();
  }

  Future<void> triggerDizzy() async {
    session.triggerOneShot(BuddyMood.dizzy, const Duration(seconds: 2));
  }

  Future<void> clearCharacter() => characters.clear();

  Future<BatteryInfo?> _battery() async {
    try {
      final battery = Battery();
      final level = await battery.batteryLevel;
      final state = await battery.batteryState;
      return BatteryInfo(
        pct: level.clamp(0, 100),
        usb: state == BatteryState.charging || state == BatteryState.full,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    _lineSub?.cancel();
    _stateSub?.cancel();
    session.removeListener(notifyListeners);
    session.dispose();
    ble.dispose();
    super.dispose();
  }
}
