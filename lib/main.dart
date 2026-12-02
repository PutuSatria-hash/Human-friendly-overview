import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'pages/home_page.dart';

void main() => runApp(const PengingatTugasApp());

class PengingatTugasApp extends StatefulWidget {
  const PengingatTugasApp({super.key});

  @override
  State<PengingatTugasApp> createState() => _PengingatTugasAppState();
}

class _PengingatTugasAppState extends State<PengingatTugasApp> {
  ThemeMode _theme = ThemeMode.system;

  void _switchTheme(Brightness current) {
    setState(() {
      _theme = current == Brightness.dark ? ThemeMode.light : ThemeMode.dark;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Pengingat Tugas Kuliah',
      theme: appTheme(Brightness.light),
      darkTheme: appTheme(Brightness.dark),
      themeMode: _theme,
      home: HomePage(onThemeChanged: _switchTheme),
    );
  }
}
