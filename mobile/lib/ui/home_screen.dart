import 'package:buddy_mobile/app_controller.dart';
import 'package:buddy_mobile/ui/buddy_face.dart';
import 'package:buddy_mobile/ui/permission_sheet.dart';
import 'package:buddy_mobile/ui/settings_screen.dart';
import 'package:buddy_mobile/ui/theme.dart';
import 'package:buddy_mobile/ui/transcript_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final s = controller.session.snapshot;
        final prompt = s.prompt;
        return Stack(
          children: [
            Scaffold(
              body: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF16382C),
                      BuddyTheme.mossDeep,
                      Color(0xFF1A2A22),
                    ],
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Claude Buddy',
                                style: GoogleFonts.syne(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                  color: BuddyTheme.amberSoft,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Transcript',
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => TranscriptScreen(
                                      controller: controller,
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.notes_rounded),
                            ),
                            IconButton(
                              tooltip: 'Settings',
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => SettingsScreen(
                                      controller: controller,
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.tune_rounded),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          s.deviceName,
                          style: GoogleFonts.literata(
                            fontSize: 16,
                            color: BuddyTheme.mist.withValues(alpha: 0.8),
                          ),
                        ),
                        const Spacer(),
                        GestureDetector(
                          onDoubleTap: () {
                            HapticFeedback.lightImpact();
                            controller.triggerDizzy();
                          },
                          child: BuddyFace(
                            mood: s.mood,
                            character: controller.characters.active,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          s.msg.isEmpty ? 'Waiting for Claude Desktop' : s.msg,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.literata(
                            fontSize: 18,
                            height: 1.3,
                            color: BuddyTheme.ink,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _StatusChip(
                          advertising: s.advertising,
                          connected: s.centralConnected || s.linkLive,
                          secure: s.secure,
                          localName: s.localName,
                          demo: s.demoMode,
                        ),
                        const Spacer(),
                        if (s.lastError != null) ...[
                          Text(
                            s.lastError!,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.literata(
                              color: BuddyTheme.danger,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        FilledButton(
                          onPressed: s.advertising
                              ? controller.stopAdvertising
                              : controller.startAdvertising,
                          child: Text(
                            s.advertising
                                ? 'Stop advertising'
                                : 'Start advertising',
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          s.advertising
                              ? 'Open Claude Desktop → Developer → Hardware Buddy → Connect, then pick ${s.localName}.'
                              : 'Start advertising so Claude Desktop can find this phone over BLE.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.literata(
                            fontSize: 13,
                            color: BuddyTheme.mist.withValues(alpha: 0.75),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (prompt != null)
              PermissionSheet(
                prompt: prompt,
                onApprove: controller.approve,
                onDeny: controller.deny,
              ),
          ],
        );
      },
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.advertising,
    required this.connected,
    required this.secure,
    required this.localName,
    required this.demo,
  });

  final bool advertising;
  final bool connected;
  final bool secure;
  final String localName;
  final bool demo;

  @override
  Widget build(BuildContext context) {
    final label = demo
        ? 'Demo mode'
        : connected
            ? (secure ? 'Linked · encrypted' : 'Linked')
            : advertising
                ? 'Advertising as $localName'
                : 'Not advertising';
    final color = connected
        ? BuddyTheme.ok
        : advertising
            ? BuddyTheme.amber
            : BuddyTheme.mist;
    return Center(
      child: AnimatedDefaultTextStyle(
        duration: const Duration(milliseconds: 250),
        style: GoogleFonts.syne(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: color,
        ),
        child: Text(label),
      ),
    );
  }
}
