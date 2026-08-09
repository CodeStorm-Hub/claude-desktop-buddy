import 'package:buddy_mobile/protocol/models.dart';
import 'package:buddy_mobile/state/session_store.dart';

enum BuddyMood {
  sleep,
  idle,
  busy,
  attention,
  celebrate,
  dizzy,
  heart,
}

extension BuddyMoodX on BuddyMood {
  String get wireName => name;

  String get label => switch (this) {
        BuddyMood.sleep => 'Sleeping',
        BuddyMood.idle => 'Idle',
        BuddyMood.busy => 'Busy',
        BuddyMood.attention => 'Needs you',
        BuddyMood.celebrate => 'Level up!',
        BuddyMood.dizzy => 'Dizzy',
        BuddyMood.heart => 'Heart',
      };
}

/// Derives mood from session state (mirrors firmware intent + README table).
BuddyMood deriveMood(SessionSnapshot s) {
  if (s.oneShot != null) return s.oneShot!;
  if (!s.linkLive) return BuddyMood.sleep;
  if (s.prompt != null || s.waiting > 0) return BuddyMood.attention;
  if (s.recentlyCompleted) return BuddyMood.celebrate;
  if (s.running >= 3) return BuddyMood.busy;
  if (s.running > 0) return BuddyMood.busy;
  return BuddyMood.idle;
}

/// Demo scenarios matching firmware `_FAKES` in data.h.
class DemoScenario {
  const DemoScenario({
    required this.name,
    required this.total,
    required this.running,
    required this.waiting,
    required this.completed,
    required this.tokens,
  });

  final String name;
  final int total;
  final int running;
  final int waiting;
  final bool completed;
  final int tokens;

  HeartbeatSnapshot toHeartbeat() {
    return HeartbeatSnapshot(
      total: total,
      running: running,
      waiting: waiting,
      msg: 'demo: $name',
      entries: [
        '10:42 demo entry',
        '10:41 yarn test',
        '10:39 reading file...',
      ],
      tokens: tokens,
      tokensToday: tokens ~/ 2,
      recentlyCompleted: completed,
      prompt: waiting > 0
          ? const PermissionPrompt(
              id: 'demo_req',
              tool: 'Bash',
              hint: 'rm -rf /tmp/foo',
            )
          : null,
    );
  }
}

const demoScenarios = <DemoScenario>[
  DemoScenario(
    name: 'asleep',
    total: 0,
    running: 0,
    waiting: 0,
    completed: false,
    tokens: 0,
  ),
  DemoScenario(
    name: 'one idle',
    total: 1,
    running: 0,
    waiting: 0,
    completed: false,
    tokens: 12000,
  ),
  DemoScenario(
    name: 'busy',
    total: 4,
    running: 3,
    waiting: 0,
    completed: false,
    tokens: 89000,
  ),
  DemoScenario(
    name: 'attention',
    total: 2,
    running: 1,
    waiting: 1,
    completed: false,
    tokens: 45000,
  ),
  DemoScenario(
    name: 'completed',
    total: 1,
    running: 0,
    waiting: 0,
    completed: true,
    tokens: 142000,
  ),
];
