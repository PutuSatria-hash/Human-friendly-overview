import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_model.dart';
import 'database/app_database.dart';
import 'pages/home_page.dart';
import 'services/task_reminder.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await TaskReminder.init();
  final database = await AppDatabase.open();
  await database.seedDemoIfEmpty();
  await TaskReminder.rescheduleAll();
  runApp(const PengingatTugasApp());
}

class PengingatTugasApp extends StatefulWidget {
  const PengingatTugasApp({super.key});

  @override
  State<PengingatTugasApp> createState() => _PengingatTugasAppState();
}

class _PengingatTugasAppState extends State<PengingatTugasApp> {
  final _model = AppModel();

  @override
  Widget build(BuildContext context) {
    return AppModelScope(
      model: _model,
      child: ListenableBuilder(
        listenable: _model,
        builder: (context, _) {
          return MaterialApp(
            title: 'Pengingat Tugas Kuliah',
            locale: const Locale('id'),
            supportedLocales: const [Locale('id'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: _model.dark ? AppTheme.dark() : AppTheme.light(),
            home: const HomePage(),
          );
        },
      ),
    );
  }
}
