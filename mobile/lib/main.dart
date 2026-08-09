import 'package:buddy_mobile/app_controller.dart';
import 'package:buddy_mobile/ui/home_screen.dart';
import 'package:buddy_mobile/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:google_fonts/google_fonts.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterForegroundTask.initCommunicationPort();
  final controller = AppController();
  await controller.init();
  runApp(BuddyApp(controller: controller));
}

class BuddyApp extends StatelessWidget {
  const BuddyApp({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Claude Buddy',
      debugShowCheckedModeBanner: false,
      theme: BuddyTheme.light(),
      home: controller.initError != null
          ? _BootError(message: controller.initError!)
          : HomeScreen(controller: controller),
    );
  }
}

class _BootError extends StatelessWidget {
  const _BootError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Could not start Claude Buddy.\n\n$message',
            textAlign: TextAlign.center,
            style: GoogleFonts.literata(fontSize: 16),
          ),
        ),
      ),
    );
  }
}
