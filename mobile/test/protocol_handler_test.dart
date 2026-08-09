import 'dart:convert';

import 'package:buddy_mobile/character/character_store.dart';
import 'package:buddy_mobile/protocol/models.dart';
import 'package:buddy_mobile/protocol/protocol_handler.dart';
import 'package:buddy_mobile/state/mood_engine.dart';
import 'package:buddy_mobile/state/session_store.dart';
import 'package:buddy_mobile/state/stats_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SessionStore session;
  late StatsStore stats;
  late CharacterStore characters;
  late SharedPreferences prefs;
  late List<Map<String, dynamic>> sent;
  late ProtocolHandler handler;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    session = SessionStore();
    stats = StatsStore(prefs);
    await stats.load();
    characters = CharacterStore(prefs);
    sent = <Map<String, dynamic>>[];
    handler = ProtocolHandler(
      session: session,
      stats: stats,
      characters: characters,
      prefs: prefs,
      send: (m) async {
        sent.add(Map<String, dynamic>.from(m));
      },
      batteryProvider: () async => const BatteryInfo(pct: 80, usb: true),
      secureProvider: () => true,
      onUnpair: () async => true,
      startedAt: DateTime.now(),
    );
  });

  tearDown(() {
    session.dispose();
  });

  test('heartbeat updates session', () async {
    await handler.handleLine(jsonEncode({
      'total': 2,
      'running': 1,
      'waiting': 1,
      'msg': 'approve: Bash',
      'entries': ['10:42 git push'],
      'tokens': 1000,
      'tokens_today': 200,
      'prompt': {
        'id': 'req_1',
        'tool': 'Bash',
        'hint': 'ls',
      },
    }));
    expect(session.snapshot.linkLive, isTrue);
    expect(session.snapshot.waiting, 1);
    expect(session.snapshot.prompt?.id, 'req_1');
    expect(session.snapshot.msg, 'approve: Bash');
    expect(session.snapshot.mood, BuddyMood.attention);
  });

  test('status command returns ack with data', () async {
    session.updateMeta(deviceName: 'Clawd', ownerName: 'Felix');
    await handler.handleLine(jsonEncode({'cmd': 'status'}));
    expect(sent, isNotEmpty);
    final ackMsg = sent.last;
    expect(ackMsg['ack'], 'status');
    expect(ackMsg['ok'], isTrue);
    expect(ackMsg['data']['name'], 'Clawd');
    expect(ackMsg['data']['sec'], isTrue);
    expect(ackMsg['data']['bat']['pct'], 80);
  });

  test('name and owner commands persist', () async {
    await handler.handleLine(jsonEncode({'cmd': 'name', 'name': 'PixelPet'}));
    await handler.handleLine(jsonEncode({'cmd': 'owner', 'name': 'Ada'}));
    expect(session.snapshot.deviceName, 'PixelPet');
    expect(session.snapshot.ownerName, 'Ada');
    expect(prefs.getString('device_name'), 'PixelPet');
    expect(sent.where((m) => m['ack'] == 'name').first['ok'], isTrue);
  });

  test('time sync is accepted', () async {
    await handler.handleLine(jsonEncode({
      'time': [1775731234, -25200],
    }));
    expect(session.syncedLocalTime, isNotNull);
  });

  test('unpair ack', () async {
    await handler.handleLine(jsonEncode({'cmd': 'unpair'}));
    expect(sent.last['ack'], 'unpair');
    expect(sent.last['ok'], isTrue);
  });

  test('permission decision helper shape', () {
    final msg = permissionDecision(id: 'req_1', decision: 'once');
    expect(msg, {
      'cmd': 'permission',
      'id': 'req_1',
      'decision': 'once',
    });
  });

  test('safeRelativePath rejects traversal', () {
    expect(CharacterStore.safeRelativePath('../x'), isNull);
    expect(CharacterStore.safeRelativePath('/etc/passwd'), isNull);
    expect(CharacterStore.safeRelativePath('manifest.json'), 'manifest.json');
  });

  test('deriveMood covers README states', () {
    expect(
      deriveMood(session.snapshot.copyWith(linkLive: false)),
      BuddyMood.sleep,
    );
    expect(
      deriveMood(session.snapshot.copyWith(
        linkLive: true,
        running: 0,
        waiting: 0,
        clearPrompt: true,
      )),
      BuddyMood.idle,
    );
    expect(
      deriveMood(session.snapshot.copyWith(linkLive: true, running: 3)),
      BuddyMood.busy,
    );
  });

  test('char_begin rejects oversized packs', () async {
    await handler.handleLine(jsonEncode({
      'cmd': 'char_begin',
      'name': 'huge',
      'total': 5 * 1024 * 1024,
    }));
    expect(sent.last['ack'], 'char_begin');
    expect(sent.last['ok'], isFalse);
  });
}
