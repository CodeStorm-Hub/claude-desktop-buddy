import 'package:buddy_mobile/protocol/models.dart';
import 'package:buddy_mobile/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class PermissionSheet extends StatelessWidget {
  const PermissionSheet({
    super.key,
    required this.prompt,
    required this.onApprove,
    required this.onDeny,
  });

  final PermissionPrompt prompt;
  final VoidCallback onApprove;
  final VoidCallback onDeny;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: BuddyTheme.mossDeep.withValues(alpha: 0.92),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Claude Buddy',
                style: GoogleFonts.syne(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: BuddyTheme.amber,
                ),
              ),
              const Spacer(),
              Text(
                'Approval needed',
                style: GoogleFonts.syne(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  height: 1.05,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                prompt.tool.isEmpty ? 'Tool request' : prompt.tool,
                style: GoogleFonts.literata(
                  fontSize: 22,
                  color: BuddyTheme.amberSoft,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                prompt.hint.isEmpty ? 'Claude wants to run a tool.' : prompt.hint,
                style: GoogleFonts.literata(
                  fontSize: 18,
                  height: 1.35,
                  color: BuddyTheme.mist,
                ),
              ),
              const Spacer(),
              FilledButton(
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  onApprove();
                },
                child: const Text('Approve once'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  onDeny();
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: BuddyTheme.danger,
                  side: const BorderSide(color: BuddyTheme.danger),
                ),
                child: const Text('Deny'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
