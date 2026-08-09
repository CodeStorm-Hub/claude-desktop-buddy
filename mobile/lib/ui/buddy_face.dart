import 'dart:math' as math;

import 'package:buddy_mobile/character/character_store.dart';
import 'package:buddy_mobile/state/mood_engine.dart';
import 'package:buddy_mobile/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class BuddyFace extends StatefulWidget {
  const BuddyFace({
    super.key,
    required this.mood,
    this.character,
  });

  final BuddyMood mood;
  final CharacterPack? character;

  @override
  State<BuddyFace> createState() => _BuddyFaceState();
}

class _BuddyFaceState extends State<BuddyFace>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breath;
  int _rotate = 0;

  @override
  void initState() {
    super.initState();
    _breath = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant BuddyFace oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mood != widget.mood) {
      _rotate++;
      _breath.duration = switch (widget.mood) {
        BuddyMood.sleep => const Duration(milliseconds: 3200),
        BuddyMood.attention => const Duration(milliseconds: 700),
        BuddyMood.busy => const Duration(milliseconds: 1100),
        _ => const Duration(milliseconds: 2200),
      };
      _breath.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pack = widget.character;
    final gif = pack?.fileForState(widget.mood.wireName, rotateIndex: _rotate);
    return AnimatedBuilder(
      animation: _breath,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_breath.value);
        final scale = 0.96 + (t * 0.08);
        final bob = math.sin(t * math.pi) * 6;
        return Transform.translate(
          offset: Offset(0, -bob),
          child: Transform.scale(
            scale: scale,
            child: gif != null
                ? Image.file(
                    gif,
                    height: 220,
                    fit: BoxFit.contain,
                    gaplessPlayback: true,
                    errorBuilder: (_, __, ___) => _AsciiPet(mood: widget.mood),
                  )
                : _AsciiPet(mood: widget.mood),
          ),
        );
      },
    );
  }
}

class _AsciiPet extends StatelessWidget {
  const _AsciiPet({required this.mood});

  final BuddyMood mood;

  @override
  Widget build(BuildContext context) {
    final art = switch (mood) {
      BuddyMood.sleep => '( - . - ) zzz',
      BuddyMood.idle => '( o . o )',
      BuddyMood.busy => '( > . < )',
      BuddyMood.attention => '( O . O ) !',
      BuddyMood.celebrate => '\\( ^ . ^ )/',
      BuddyMood.dizzy => '( @ . @ )',
      BuddyMood.heart => '( ♥ . ♥ )',
    };
    final color = switch (mood) {
      BuddyMood.attention => BuddyTheme.amber,
      BuddyMood.heart => BuddyTheme.danger,
      BuddyMood.celebrate => BuddyTheme.amberSoft,
      BuddyMood.busy => BuddyTheme.mist,
      _ => BuddyTheme.ok,
    };
    return Container(
      height: 220,
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            art,
            textAlign: TextAlign.center,
            style: GoogleFonts.syne(
              fontSize: 34,
              fontWeight: FontWeight.w700,
              color: color,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            mood.label,
            style: GoogleFonts.literata(
              fontSize: 16,
              color: BuddyTheme.mist.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }
}
