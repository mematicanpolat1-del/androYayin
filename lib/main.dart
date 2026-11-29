import 'package:flutter/material.dart';
import 'screens/dj_console_screen.dart';

void main() {
  runApp(const AndroYayinApp());
}

class AndroYayinApp extends StatelessWidget {
  const AndroYayinApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AndroYayın DJ',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        primaryColor: Colors.blueAccent,
        scaffoldBackgroundColor: const Color(0xFF121212),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1F1F1F),
          elevation: 0,
        ),
      ),
      home: const DjConsoleScreen(),
    );
  }
}
