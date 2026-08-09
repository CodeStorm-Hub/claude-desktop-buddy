import 'package:buddy_mobile/app_controller.dart';
import 'package:buddy_mobile/character/character_store.dart';
import 'package:buddy_mobile/state/stats_store.dart';
import 'package:buddy_mobile/ui/home_screen.dart';
import 'package:buddy_mobile/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('home shows Claude Buddy brand', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final controller = AppController();
    controller.prefs = prefs;
    controller.stats = StatsStore(prefs);
    await controller.stats.load();
    controller.characters = CharacterStore(prefs);
    controller.ready = true;

    await tester.pumpWidget(
      MaterialApp(
        theme: BuddyTheme.light(),
        home: HomeScreen(controller: controller),
      ),
    );
    // google_fonts may try to fetch; settle first frame only
    await tester.pump();

    expect(find.text('Claude Buddy'), findsOneWidget);
    expect(find.text('Start advertising'), findsOneWidget);
  });
}
