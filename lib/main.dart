import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'registration_wizard.dart';
import 'admin_dashboard.dart';

import 'firebase_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = true;
  await FirebaseService.init();
  runApp(const AcademyApp());
}

class AcademyApp extends StatelessWidget {
  const AcademyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final isAdmin = (html.window.location.search ?? '').contains('admin');

    final baseTextTheme = ThemeData.light().textTheme;
    final ibmTextTheme = GoogleFonts.ibmPlexSansArabicTextTheme(baseTextTheme).apply(
      bodyColor: const Color(0xFF111827),
      displayColor: const Color(0xFF111827),
    );

    return MaterialApp(
      title: 'زيرو وان أكاديمي',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFFFFFFF),
        colorScheme: const ColorScheme.light(
          surface: Color(0xFFFFFFFF),
          primary: Color(0xFF7C3AED),
          secondary: Color(0xFF9333EA),
        ),
        textTheme: ibmTextTheme,
      ),
      locale: const Locale('ar', 'EG'),
      supportedLocales: const [Locale('ar', 'EG')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: isAdmin ? const AdminDashboard() : const RegistrationWizard(),
    );
  }
}
