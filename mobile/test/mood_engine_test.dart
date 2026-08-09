import 'package:buddy_mobile/state/mood_engine.dart';
import 'package:buddy_mobile/state/session_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('demo scenarios produce heartbeats', () {
    final attention = demoScenarios.firstWhere((s) => s.name == 'attention');
    final hb = attention.toHeartbeat();
    expect(hb.waiting, 1);
    expect(hb.prompt?.tool, 'Bash');
  });

  test('session demo mode cycles', () async {
    final store = SessionStore();
    addTearDown(store.dispose);
    store.setDemoMode(true);
    expect(store.snapshot.demoMode, isTrue);
    // Allow first tick
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(store.snapshot.msg.startsWith('demo:'), isTrue);
  });
}
