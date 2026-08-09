import 'dart:async';

import 'package:buddy_mobile/protocol/models.dart';
import 'package:buddy_mobile/state/mood_engine.dart';
import 'package:flutter/foundation.dart';

class SessionSnapshot {
  const SessionSnapshot({
    required this.advertising,
    required this.centralConnected,
    required this.linkLive,
    required this.secure,
    required this.demoMode,
    required this.total,
    required this.running,
    required this.waiting,
    required this.msg,
    required this.entries,
    required this.tokens,
    required this.tokensToday,
    required this.recentlyCompleted,
    required this.deviceName,
    required this.ownerName,
    required this.localName,
    this.prompt,
    this.oneShot,
    this.passkey,
    this.lastError,
  });

  final bool advertising;
  final bool centralConnected;
  final bool linkLive;
  final bool secure;
  final bool demoMode;
  final int total;
  final int running;
  final int waiting;
  final String msg;
  final List<String> entries;
  final int tokens;
  final int tokensToday;
  final bool recentlyCompleted;
  final String deviceName;
  final String ownerName;
  final String localName;
  final PermissionPrompt? prompt;
  final BuddyMood? oneShot;
  final int? passkey;
  final String? lastError;

  BuddyMood get mood => deriveMood(this);

  SessionSnapshot copyWith({
    bool? advertising,
    bool? centralConnected,
    bool? linkLive,
    bool? secure,
    bool? demoMode,
    int? total,
    int? running,
    int? waiting,
    String? msg,
    List<String>? entries,
    int? tokens,
    int? tokensToday,
    bool? recentlyCompleted,
    String? deviceName,
    String? ownerName,
    String? localName,
    PermissionPrompt? prompt,
    bool clearPrompt = false,
    BuddyMood? oneShot,
    bool clearOneShot = false,
    int? passkey,
    bool clearPasskey = false,
    String? lastError,
    bool clearError = false,
  }) {
    return SessionSnapshot(
      advertising: advertising ?? this.advertising,
      centralConnected: centralConnected ?? this.centralConnected,
      linkLive: linkLive ?? this.linkLive,
      secure: secure ?? this.secure,
      demoMode: demoMode ?? this.demoMode,
      total: total ?? this.total,
      running: running ?? this.running,
      waiting: waiting ?? this.waiting,
      msg: msg ?? this.msg,
      entries: entries ?? this.entries,
      tokens: tokens ?? this.tokens,
      tokensToday: tokensToday ?? this.tokensToday,
      recentlyCompleted: recentlyCompleted ?? this.recentlyCompleted,
      deviceName: deviceName ?? this.deviceName,
      ownerName: ownerName ?? this.ownerName,
      localName: localName ?? this.localName,
      prompt: clearPrompt ? null : (prompt ?? this.prompt),
      oneShot: clearOneShot ? null : (oneShot ?? this.oneShot),
      passkey: clearPasskey ? null : (passkey ?? this.passkey),
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}

class SessionStore extends ChangeNotifier {
  SessionStore();

  static const staleAfter = Duration(seconds: 30);

  SessionSnapshot _snapshot = const SessionSnapshot(
    advertising: false,
    centralConnected: false,
    linkLive: false,
    secure: false,
    demoMode: false,
    total: 0,
    running: 0,
    waiting: 0,
    msg: 'Waiting for Claude Desktop',
    entries: <String>[],
    tokens: 0,
    tokensToday: 0,
    recentlyCompleted: false,
    deviceName: 'Clawd',
    ownerName: '',
    localName: 'ClaudeA1',
  );

  DateTime? _lastLiveAt;
  DateTime? _promptSince;
  Timer? _staleTimer;
  Timer? _oneShotTimer;
  Timer? _demoTimer;
  int _demoIdx = 0;
  DateTime? _clockSyncedAt;
  Duration _tzOffset = Duration.zero;
  int _epochBase = 0;

  SessionSnapshot get snapshot => _snapshot;
  DateTime? get lastLiveAt => _lastLiveAt;
  DateTime? get promptSince => _promptSince;

  DateTime? get syncedLocalTime {
    if (_clockSyncedAt == null) return null;
    final elapsed = DateTime.now().difference(_clockSyncedAt!);
    return DateTime.fromMillisecondsSinceEpoch(
      (_epochBase + _tzOffset.inSeconds) * 1000 + elapsed.inMilliseconds,
      isUtc: true,
    );
  }

  void updateMeta({
    String? deviceName,
    String? ownerName,
    String? localName,
  }) {
    _snapshot = _snapshot.copyWith(
      deviceName: deviceName,
      ownerName: ownerName,
      localName: localName,
    );
    notifyListeners();
  }

  void setAdvertising(bool value) {
    _snapshot = _snapshot.copyWith(advertising: value);
    notifyListeners();
  }

  void setCentralConnected(bool value) {
    _snapshot = _snapshot.copyWith(centralConnected: value);
    if (!value && !_snapshot.demoMode) {
      _markStale();
    }
    notifyListeners();
  }

  void setSecure(bool value) {
    _snapshot = _snapshot.copyWith(secure: value);
    notifyListeners();
  }

  void setPasskey(int? passkey) {
    _snapshot = _snapshot.copyWith(
      passkey: passkey,
      clearPasskey: passkey == null,
    );
    notifyListeners();
  }

  void setError(String? error) {
    _snapshot = _snapshot.copyWith(
      lastError: error,
      clearError: error == null,
    );
    notifyListeners();
  }

  void applyHeartbeat(HeartbeatSnapshot hb, {required bool fromDemo}) {
    if (_snapshot.demoMode && !fromDemo) return;
    _lastLiveAt = DateTime.now();
    if (hb.prompt != null) {
      if (_promptSince == null ||
          _snapshot.prompt?.id != hb.prompt!.id) {
        _promptSince = DateTime.now();
      }
    } else {
      _promptSince = null;
    }
    _snapshot = _snapshot.copyWith(
      linkLive: true,
      total: hb.total,
      running: hb.running,
      waiting: hb.waiting,
      msg: hb.msg.isEmpty ? _snapshot.msg : hb.msg,
      entries: hb.entries,
      tokens: hb.tokens,
      tokensToday: hb.tokensToday,
      recentlyCompleted: hb.recentlyCompleted,
      prompt: hb.prompt,
      clearPrompt: hb.prompt == null,
    );
    _armStaleTimer();
    notifyListeners();
  }

  void applyTimeSync(int epochSec, int tzOffsetSec) {
    _epochBase = epochSec;
    _tzOffset = Duration(seconds: tzOffsetSec);
    _clockSyncedAt = DateTime.now();
    _touchLive();
    notifyListeners();
  }

  void clearPrompt() {
    _promptSince = null;
    _snapshot = _snapshot.copyWith(clearPrompt: true, waiting: 0);
    notifyListeners();
  }

  void triggerOneShot(BuddyMood mood, Duration duration) {
    _oneShotTimer?.cancel();
    _snapshot = _snapshot.copyWith(oneShot: mood);
    notifyListeners();
    _oneShotTimer = Timer(duration, () {
      _snapshot = _snapshot.copyWith(clearOneShot: true);
      notifyListeners();
    });
  }

  void setDemoMode(bool on) {
    _demoTimer?.cancel();
    _demoIdx = 0;
    _snapshot = _snapshot.copyWith(demoMode: on);
    if (on) {
      _tickDemo();
      _demoTimer = Timer.periodic(const Duration(seconds: 8), (_) => _tickDemo());
    } else {
      _markStale();
    }
    notifyListeners();
  }

  void _tickDemo() {
    final scenario = demoScenarios[_demoIdx % demoScenarios.length];
    _demoIdx++;
    final hb = scenario.toHeartbeat();
    if (scenario.total == 0 && !scenario.completed) {
      _snapshot = _snapshot.copyWith(
        linkLive: false,
        total: 0,
        running: 0,
        waiting: 0,
        msg: 'demo: asleep',
        entries: const [],
        tokens: 0,
        tokensToday: 0,
        recentlyCompleted: false,
        clearPrompt: true,
      );
      notifyListeners();
      return;
    }
    applyHeartbeat(hb, fromDemo: true);
  }

  void _touchLive() {
    _lastLiveAt = DateTime.now();
    if (!_snapshot.linkLive) {
      _snapshot = _snapshot.copyWith(linkLive: true);
    }
    _armStaleTimer();
  }

  void noteTraffic() => _touchLive();

  void _armStaleTimer() {
    _staleTimer?.cancel();
    if (_snapshot.demoMode) return;
    _staleTimer = Timer(staleAfter, _markStale);
  }

  void _markStale() {
    if (_snapshot.demoMode) return;
    _snapshot = _snapshot.copyWith(
      linkLive: false,
      total: 0,
      running: 0,
      waiting: 0,
      msg: 'No Claude connected',
      entries: const [],
      recentlyCompleted: false,
      clearPrompt: true,
    );
    notifyListeners();
  }

  @override
  void dispose() {
    _staleTimer?.cancel();
    _oneShotTimer?.cancel();
    _demoTimer?.cancel();
    super.dispose();
  }
}
