import 'package:buddy_mobile/app_controller.dart';
import 'package:buddy_mobile/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _suffix;

  @override
  void initState() {
    super.initState();
    final current = widget.controller.session.snapshot.localName
        .replaceFirst('Claude', '');
    _suffix = TextEditingController(text: current == '??' ? '' : current);
  }

  @override
  void dispose() {
    _suffix.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return AnimatedBuilder(
      animation: c,
      builder: (context, _) {
        final s = c.session.snapshot;
        final stats = c.stats.stats;
        return Scaffold(
          appBar: AppBar(title: const Text('Settings')),
          body: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [BuddyTheme.moss, BuddyTheme.mossDeep],
              ),
            ),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text('Advertising name',
                    style: GoogleFonts.syne(
                        fontWeight: FontWeight.w700, fontSize: 18)),
                const SizedBox(height: 8),
                Text(
                  'Advertises as Claude + 2 chars (Android BLE packet limit). '
                  'Claude Desktop filters names starting with “Claude”.',
                  style: GoogleFonts.literata(
                      color: BuddyTheme.mist, fontSize: 14),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _suffix,
                  maxLength: 2,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    labelText: 'Suffix',
                    prefixText: 'Claude',
                    filled: true,
                    fillColor: BuddyTheme.mossDeep.withValues(alpha: 0.5),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onSubmitted: (v) => c.setNameSuffix(v),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => c.setNameSuffix(_suffix.text),
                    child: const Text('Save suffix'),
                  ),
                ),
                const SizedBox(height: 20),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Demo mode',
                      style: GoogleFonts.syne(fontWeight: FontWeight.w600)),
                  subtitle: Text(
                    'Cycle fake sessions without Claude Desktop',
                    style: GoogleFonts.literata(color: BuddyTheme.mist),
                  ),
                  value: s.demoMode,
                  activeColor: BuddyTheme.amber,
                  onChanged: c.setDemoMode,
                ),
                const SizedBox(height: 12),
                Text('Stats',
                    style: GoogleFonts.syne(
                        fontWeight: FontWeight.w700, fontSize: 18)),
                const SizedBox(height: 8),
                Text(
                  'Approvals ${stats.approvals} · Denials ${stats.denials} · Level ${stats.level}',
                  style: GoogleFonts.literata(color: BuddyTheme.mist),
                ),
                const SizedBox(height: 20),
                Text('Character pack',
                    style: GoogleFonts.syne(
                        fontWeight: FontWeight.w700, fontSize: 18)),
                const SizedBox(height: 8),
                Text(
                  c.characters.active == null
                      ? 'Using built-in face. Drop a folder on Claude Desktop Hardware Buddy to push GIFs.'
                      : 'Active: ${c.characters.active!.name}',
                  style: GoogleFonts.literata(color: BuddyTheme.mist),
                ),
                if (c.characters.active != null)
                  TextButton(
                    onPressed: () async {
                      await c.clearCharacter();
                      if (context.mounted) setState(() {});
                    },
                    child: const Text('Delete character'),
                  ),
                const SizedBox(height: 20),
                Text('Unpair / Forget',
                    style: GoogleFonts.syne(
                        fontWeight: FontWeight.w700, fontSize: 18)),
                const SizedBox(height: 8),
                Text(
                  'When Claude Desktop sends Forget, this app clears what it can. '
                  'On iOS you usually also need Settings → Bluetooth → forget the device. '
                  'Link encryption (“sec”) is best-effort; mobile stacks may use Just Works.',
                  style: GoogleFonts.literata(
                      color: BuddyTheme.mist, fontSize: 14, height: 1.35),
                ),
                const SizedBox(height: 20),
                Text('Owner: ${s.ownerName.isEmpty ? '—' : s.ownerName}',
                    style: GoogleFonts.literata(color: BuddyTheme.mist)),
                Text('Device name: ${s.deviceName}',
                    style: GoogleFonts.literata(color: BuddyTheme.mist)),
                Text('Secure: ${s.secure}',
                    style: GoogleFonts.literata(color: BuddyTheme.mist)),
              ],
            ),
          ),
        );
      },
    );
  }
}
