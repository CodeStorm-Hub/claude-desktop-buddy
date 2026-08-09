class PermissionPrompt {
  const PermissionPrompt({
    required this.id,
    required this.tool,
    required this.hint,
  });

  final String id;
  final String tool;
  final String hint;

  factory PermissionPrompt.fromJson(Map<String, dynamic> json) {
    return PermissionPrompt(
      id: json['id']?.toString() ?? '',
      tool: json['tool']?.toString() ?? '',
      hint: json['hint']?.toString() ?? '',
    );
  }
}

class HeartbeatSnapshot {
  const HeartbeatSnapshot({
    required this.total,
    required this.running,
    required this.waiting,
    required this.msg,
    required this.entries,
    required this.tokens,
    required this.tokensToday,
    this.recentlyCompleted = false,
    this.prompt,
  });

  final int total;
  final int running;
  final int waiting;
  final String msg;
  final List<String> entries;
  final int tokens;
  final int tokensToday;
  final bool recentlyCompleted;
  final PermissionPrompt? prompt;

  factory HeartbeatSnapshot.fromJson(Map<String, dynamic> json) {
    final entriesRaw = json['entries'];
    final entries = <String>[];
    if (entriesRaw is List) {
      for (final e in entriesRaw) {
        entries.add(e?.toString() ?? '');
      }
    }
    PermissionPrompt? prompt;
    final pr = json['prompt'];
    if (pr is Map<String, dynamic>) {
      prompt = PermissionPrompt.fromJson(pr);
    } else if (pr is Map) {
      prompt = PermissionPrompt.fromJson(Map<String, dynamic>.from(pr));
    }
    return HeartbeatSnapshot(
      total: _asInt(json['total']),
      running: _asInt(json['running']),
      waiting: _asInt(json['waiting']),
      msg: json['msg']?.toString() ?? '',
      entries: entries,
      tokens: _asInt(json['tokens']),
      tokensToday: _asInt(json['tokens_today']),
      recentlyCompleted: json['completed'] == true,
      prompt: prompt,
    );
  }
}

class BatteryInfo {
  const BatteryInfo({
    required this.pct,
    this.mV,
    this.mA,
    this.usb = false,
  });

  final int pct;
  final int? mV;
  final int? mA;
  final bool usb;

  Map<String, dynamic> toJson() => {
        'pct': pct,
        if (mV != null) 'mV': mV,
        if (mA != null) 'mA': mA,
        'usb': usb,
      };
}

class BuddyStats {
  BuddyStats({
    this.approvals = 0,
    this.denials = 0,
    this.velocity = 0,
    this.napSeconds = 0,
    this.level = 1,
  });

  int approvals;
  int denials;
  int velocity;
  int napSeconds;
  int level;

  Map<String, dynamic> toJson() => {
        'appr': approvals,
        'deny': denials,
        'vel': velocity,
        'nap': napSeconds,
        'lvl': level,
      };

  Map<String, dynamic> toPrefs() => {
        'approvals': approvals,
        'denials': denials,
        'velocity': velocity,
        'napSeconds': napSeconds,
        'level': level,
      };

  factory BuddyStats.fromPrefs(Map<String, dynamic> json) {
    return BuddyStats(
      approvals: _asInt(json['approvals']),
      denials: _asInt(json['denials']),
      velocity: _asInt(json['velocity']),
      napSeconds: _asInt(json['napSeconds']),
      level: _asInt(json['level'], fallback: 1),
    );
  }
}

class StatusData {
  const StatusData({
    required this.name,
    required this.sec,
    this.owner,
    this.bat,
    this.sys,
    this.stats,
  });

  final String name;
  final bool sec;
  final String? owner;
  final BatteryInfo? bat;
  final Map<String, dynamic>? sys;
  final BuddyStats? stats;

  Map<String, dynamic> toJson() => {
        'name': name,
        'sec': sec,
        if (owner != null && owner!.isNotEmpty) 'owner': owner,
        if (bat != null) 'bat': bat!.toJson(),
        if (sys != null) 'sys': sys,
        if (stats != null) 'stats': stats!.toJson(),
      };
}

Map<String, dynamic> ack({
  required String cmd,
  required bool ok,
  int n = 0,
  String? error,
  Map<String, dynamic>? data,
}) {
  return {
    'ack': cmd,
    'ok': ok,
    'n': n,
    if (error != null) 'error': error,
    if (data != null) 'data': data,
  };
}

Map<String, dynamic> permissionDecision({
  required String id,
  required String decision,
}) {
  return {
    'cmd': 'permission',
    'id': id,
    'decision': decision,
  };
}

int _asInt(Object? value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}
