import 'package:flutter/material.dart';
import 'pages/team_page.dart';

// Definisi warna yang digunakan pada UI
const Color kPrimaryColor = Color(0xFF766AFF);
const Color kBgColor = Color(0xFFF3F4F6);
const Color kFitColor = Color(0xFF10B981);
const Color kModerateColor = Color(0xFFF59E0B);
const Color kNotFitColor = Color(0xFFEF4444);

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'FitSense',
      theme: ThemeData(
        fontFamily: 'Poppins',
        scaffoldBackgroundColor: kBgColor,
      ),
      home: TeamPage(),
    );
  }
}