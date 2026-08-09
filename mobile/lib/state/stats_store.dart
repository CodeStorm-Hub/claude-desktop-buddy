import 'dart:convert';

import 'package:buddy_mobile/protocol/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StatsStore {
  StatsStore(this._prefs);

  final SharedPreferences _prefs;
  static const _key = 'buddy_stats';
  static const _tokensKey = 'bridge_tokens';
  static const _levelStep = 50000;

  BuddyStats _stats = BuddyStats();
  int _lastBridgeTokens = 0;

  BuddyStats get stats => _stats;

  Future<void> load() async {
    final raw = _prefs.getString(_key);
    if (raw != null) {
      final map = jsonDecode(raw);
      if (map is Map) {
        _stats = BuddyStats.fromPrefs(Map<String, dynamic>.from(map));
      }
    }
    _lastBridgeTokens = _prefs.getInt(_tokensKey) ?? 0;
  }

  Future<void> _persist() async {
    await _prefs.setString(_key, jsonEncode(_stats.toPrefs()));
    await _prefs.setInt(_tokensKey, _lastBridgeTokens);
  }

  Future<void> recordApproval({required bool fast}) async {
    _stats.approvals += 1;
    if (fast) {
      // heart one-shot is triggered by caller
    }
    await _persist();
  }

  Future<void> recordDenial() async {
    _stats.denials += 1;
    await _persist();
  }

  /// Returns true when a level-up celebration should fire.
  Future<bool> onBridgeTokens(int tokens) async {
    if (tokens <= _lastBridgeTokens) {
      _lastBridgeTokens = tokens;
      await _persist();
      return false;
    }
    final prevLevel = (_lastBridgeTokens ~/ _levelStep) + 1;
    final nextLevel = (tokens ~/ _levelStep) + 1;
    _lastBridgeTokens = tokens;
    _stats.level = nextLevel;
    await _persist();
    return nextLevel > prevLevel;
  }

  Future<void> reset() async {
    _stats = BuddyStats();
    _lastBridgeTokens = 0;
    await _persist();
  }
}
