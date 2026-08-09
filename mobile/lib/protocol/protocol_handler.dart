import 'dart:convert';
import 'dart:io';

import 'package:buddy_mobile/character/character_store.dart';
import 'package:buddy_mobile/protocol/models.dart';
import 'package:buddy_mobile/state/mood_engine.dart';
import 'package:buddy_mobile/state/session_store.dart';
import 'package:buddy_mobile/state/stats_store.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

typedef AckSender = Future<void> Function(Map<String, dynamic> message);
typedef BatteryProvider = Future<BatteryInfo?> Function();
typedef SecureProvider = bool Function();
typedef UnpairHandler = Future<bool> Function();

/// Parses inbound NDJSON lines and produces acks / session updates.
class ProtocolHandler {
  ProtocolHandler({
    required this.session,
    required this.stats,
    required this.characters,
    required this.prefs,
    required this.send,
    required this.batteryProvider,
    required this.secureProvider,
    required this.onUnpair,
    required this.startedAt,
  });

  final SessionStore session;
  final StatsStore stats;
  final CharacterStore characters;
  final SharedPreferences prefs;
  final AckSender send;
  final BatteryProvider batteryProvider;
  final SecureProvider secureProvider;
  final UnpairHandler onUnpair;
  final DateTime startedAt;

  bool _xferActive = false;
  String _xferName = '';
  IOSink? _fileSink;
  File? _currentFile;
  int _expected = 0;
  int _written = 0;
  Directory? _xferDir;

  Future<void> handleLine(String line) async {
    session.noteTraffic();
    Map<String, dynamic> doc;
    try {
      final decoded = jsonDecode(line);
      if (decoded is! Map) return;
      doc = Map<String, dynamic>.from(decoded);
    } catch (_) {
      return;
    }

    if (doc.containsKey('time') && doc['time'] is List) {
      final t = doc['time'] as List;
      if (t.length >= 2) {
        final epoch = _asInt(t[0]);
        final tz = _asInt(t[1]);
        session.applyTimeSync(epoch, tz);
      }
      return;
    }

    final cmd = doc['cmd']?.toString();
    if (cmd != null) {
      await _handleCommand(cmd, doc);
      return;
    }

    if (doc['evt']?.toString() == 'turn') {
      // Optional: could surface latest assistant text; keep lightweight.
      return;
    }

    // Heartbeat snapshot (has total/running/waiting/msg/etc.)
    if (doc.containsKey('total') ||
        doc.containsKey('running') ||
        doc.containsKey('msg') ||
        doc.containsKey('prompt')) {
      final hb = HeartbeatSnapshot.fromJson(doc);
      final leveled = await stats.onBridgeTokens(hb.tokens);
      session.applyHeartbeat(hb, fromDemo: false);
      if (leveled) {
        session.triggerOneShot(BuddyMood.celebrate, const Duration(seconds: 3));
      }
    }
  }

  Future<void> _handleCommand(String cmd, Map<String, dynamic> doc) async {
    switch (cmd) {
      case 'name':
        final name = doc['name']?.toString();
        if (name != null && name.isNotEmpty) {
          session.updateMeta(deviceName: name);
          await prefs.setString('device_name', name);
          await send(ack(cmd: 'name', ok: true));
        } else {
          await send(ack(cmd: 'name', ok: false, error: 'missing name'));
        }
      case 'owner':
        final name = doc['name']?.toString();
        if (name != null && name.isNotEmpty) {
          session.updateMeta(ownerName: name);
          await prefs.setString('owner_name', name);
          await send(ack(cmd: 'owner', ok: true));
        } else {
          await send(ack(cmd: 'owner', ok: false, error: 'missing name'));
        }
      case 'status':
        final bat = await batteryProvider();
        final up = DateTime.now().difference(startedAt).inSeconds;
        final data = StatusData(
          name: session.snapshot.deviceName,
          owner: session.snapshot.ownerName,
          sec: secureProvider(),
          bat: bat,
          sys: {'up': up},
          stats: stats.stats,
        );
        await send(ack(cmd: 'status', ok: true, data: data.toJson()));
      case 'unpair':
        final ok = await onUnpair();
        await send(
          ack(
            cmd: 'unpair',
            ok: ok,
            error: ok
                ? null
                : 'Forget the device in system Bluetooth settings',
          ),
        );
      case 'species':
        await send(ack(cmd: 'species', ok: true));
      case 'char_begin':
        await _charBegin(doc);
      case 'file':
        await _fileBegin(doc);
      case 'chunk':
        await _chunk(doc);
      case 'file_end':
        await _fileEnd();
      case 'char_end':
        await _charEnd();
      case 'permission':
        // Desktop does not send permission; device does. Ignore if echoed.
        break;
      default:
        if (_xferActive) {
          await send(ack(cmd: cmd, ok: false, error: 'unknown xfer cmd'));
        }
    }
  }

  Future<void> _charBegin(Map<String, dynamic> doc) async {
    final name = doc['name']?.toString() ?? 'pet';
    final total = _asInt(doc['total']);
    if (total > 1800 * 1024) {
      await send(
        ack(
          cmd: 'char_begin',
          ok: false,
          error: 'need ${total ~/ 1024}K, max 1800K',
        ),
      );
      return;
    }
    try {
      _xferDir = await characters.prepareReceive(name);
      _xferName = name;
      _xferActive = true;
      await send(ack(cmd: 'char_begin', ok: true));
    } catch (e) {
      await send(ack(cmd: 'char_begin', ok: false, error: e.toString()));
    }
  }

  Future<void> _fileBegin(Map<String, dynamic> doc) async {
    if (!_xferActive || _xferDir == null) {
      await send(ack(cmd: 'file', ok: false, error: 'no transfer'));
      return;
    }
    final path = doc['path']?.toString();
    final safe = path == null ? null : CharacterStore.safeRelativePath(path);
    if (safe == null) {
      await send(ack(cmd: 'file', ok: false, error: 'bad path'));
      return;
    }
    _expected = _asInt(doc['size']);
    _written = 0;
    await _fileSink?.close();
    _currentFile = File(p.join(_xferDir!.path, safe));
    await _currentFile!.parent.create(recursive: true);
    _fileSink = _currentFile!.openWrite();
    await send(ack(cmd: 'file', ok: true));
  }

  Future<void> _chunk(Map<String, dynamic> doc) async {
    if (!_xferActive || _fileSink == null) {
      await send(ack(cmd: 'chunk', ok: false));
      return;
    }
    final b64 = doc['d']?.toString();
    if (b64 == null) {
      await send(ack(cmd: 'chunk', ok: false, error: 'missing d'));
      return;
    }
    try {
      final bytes = base64Decode(b64);
      _fileSink!.add(bytes);
      _written += bytes.length;
      await send(ack(cmd: 'chunk', ok: true, n: _written));
    } catch (e) {
      await send(ack(cmd: 'chunk', ok: false, error: e.toString()));
    }
  }

  Future<void> _fileEnd() async {
    await _fileSink?.flush();
    await _fileSink?.close();
    _fileSink = null;
    final ok = _expected == 0 || _written == _expected;
    await send(ack(cmd: 'file_end', ok: ok, n: _written));
    _currentFile = null;
    _written = 0;
    _expected = 0;
  }

  Future<void> _charEnd() async {
    await _fileSink?.close();
    _fileSink = null;
    _xferActive = false;
    final ok = await characters.finalize(_xferName);
    await send(ack(cmd: 'char_end', ok: ok));
  }

  Future<void> sendPermission({
    required String id,
    required String decision,
  }) {
    return send(permissionDecision(id: id, decision: decision));
  }

  int _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }
}
