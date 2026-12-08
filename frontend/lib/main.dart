import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'pages/homePage.dart';
import 'pages/artistHomePage.dart';
import 'services/auth_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AuthService.tryAutoLogin();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Determine initial page based on role
    Widget home;
    if (AuthService.currentUser?.role == 'artist') {
      home = const artistHomePage();
    } else {
      home = const homePage();
    }

    return MaterialApp(
      title: 'AVen Commission',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF1A1D2E),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFB5FF3A),
          surface: Color(0xFF252840),
        ),
        textTheme: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme),
      ),
      home: home,
    );
  }
}






