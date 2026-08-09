import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CharacterColors {
  const CharacterColors({
    required this.body,
    required this.bg,
    required this.text,
    required this.textDim,
    required this.ink,
  });

  final String body;
  final String bg;
  final String text;
  final String textDim;
  final String ink;

  factory CharacterColors.fromJson(Map<String, dynamic> json) {
    return CharacterColors(
      body: json['body']?.toString() ?? '#6B8E23',
      bg: json['bg']?.toString() ?? '#0B1C16',
      text: json['text']?.toString() ?? '#FFFFFF',
      textDim: json['textDim']?.toString() ?? '#808080',
      ink: json['ink']?.toString() ?? '#000000',
    );
  }
}

class CharacterPack {
  const CharacterPack({
    required this.name,
    required this.dir,
    required this.colors,
    required this.states,
  });

  final String name;
  final Directory dir;
  final CharacterColors colors;
  final Map<String, List<String>> states;

  File? fileForState(String state, {int rotateIndex = 0}) {
    final list = states[state];
    if (list == null || list.isEmpty) return null;
    final name = list[rotateIndex % list.length];
    final f = File(p.join(dir.path, name));
    return f.existsSync() ? f : null;
  }
}

class CharacterStore {
  CharacterStore(this._prefs);

  final SharedPreferences _prefs;
  static const _activeKey = 'active_character';

  CharacterPack? _active;
  CharacterPack? get active => _active;

  Future<Directory> _root() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'characters'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<void> load() async {
    final name = _prefs.getString(_activeKey);
    if (name == null || name.isEmpty) return;
    _active = await loadPack(name);
  }

  Future<CharacterPack?> loadPack(String name) async {
    final root = await _root();
    final dir = Directory(p.join(root.path, name));
    final manifestFile = File(p.join(dir.path, 'manifest.json'));
    if (!await manifestFile.exists()) return null;
    final json = jsonDecode(await manifestFile.readAsString());
    if (json is! Map) return null;
    final map = Map<String, dynamic>.from(json);
    final colorsRaw = map['colors'];
    final colors = colorsRaw is Map
        ? CharacterColors.fromJson(Map<String, dynamic>.from(colorsRaw))
        : CharacterColors.fromJson(const {});
    final statesRaw = map['states'];
    final states = <String, List<String>>{};
    if (statesRaw is Map) {
      statesRaw.forEach((key, value) {
        if (value is String) {
          states[key.toString()] = [value];
        } else if (value is List) {
          states[key.toString()] =
              value.map((e) => e.toString()).toList(growable: false);
        }
      });
    }
    return CharacterPack(
      name: map['name']?.toString() ?? name,
      dir: dir,
      colors: colors,
      states: states,
    );
  }

  Future<Directory> prepareReceive(String name) async {
    final root = await _root();
    if (await root.exists()) {
      await for (final entity in root.list()) {
        if (entity is Directory) {
          await entity.delete(recursive: true);
        } else if (entity is File) {
          await entity.delete();
        }
      }
    } else {
      await root.create(recursive: true);
    }
    final dir = Directory(p.join(root.path, name));
    await dir.create(recursive: true);
    return dir;
  }

  /// Reject path traversal / absolute paths per REFERENCE.md.
  static String? safeRelativePath(String path) {
    if (path.isEmpty) return null;
    if (path.startsWith('/') || path.startsWith('\\')) return null;
    if (path.contains('..')) return null;
    if (path.contains(':')) return null;
    final normalized = p.normalize(path);
    if (normalized.startsWith('..')) return null;
    return normalized;
  }

  Future<bool> finalize(String name) async {
    final pack = await loadPack(name);
    if (pack == null) return false;
    _active = pack;
    await _prefs.setString(_activeKey, name);
    return true;
  }

  Future<void> clear() async {
    _active = null;
    await _prefs.remove(_activeKey);
    final root = await _root();
    if (await root.exists()) {
      await root.delete(recursive: true);
    }
  }
}
