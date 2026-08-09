import 'package:buddy_mobile/app_controller.dart';
import 'package:buddy_mobile/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class TranscriptScreen extends StatelessWidget {
  const TranscriptScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final s = controller.session.snapshot;
        return Scaffold(
          appBar: AppBar(title: const Text('Transcript')),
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
                Text(
                  'Sessions',
                  style: GoogleFonts.syne(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${s.total} total · ${s.running} running · ${s.waiting} waiting',
                  style: GoogleFonts.literata(color: BuddyTheme.mist),
                ),
                const SizedBox(height: 8),
                Text(
                  'Tokens today: ${s.tokensToday} · lifetime: ${s.tokens}',
                  style: GoogleFonts.literata(color: BuddyTheme.mist),
                ),
                const SizedBox(height: 24),
                Text(
                  'Recent',
                  style: GoogleFonts.syne(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                if (s.entries.isEmpty)
                  Text(
                    'No transcript lines yet.',
                    style: GoogleFonts.literata(color: BuddyTheme.mist),
                  )
                else
                  ...s.entries.map(
                    (e) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        e,
                        style: GoogleFonts.literata(
                          fontSize: 16,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
