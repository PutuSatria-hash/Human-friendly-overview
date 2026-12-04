import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pengingat_tugas_kuliah/pages/course_form_page.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  testWidgets(
    'Kembali menunggu penulisan dan form mengembalikan hasil simpan',
    (tester) async {
      final insert = Completer<int>();
      databaseFactory = databaseFactorySqflitePlugin;
      var writes = 0;
      const channel = MethodChannel('com.tekartik.sqflite');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        switch (call.method) {
          case 'getDatabasesPath':
            return '/data';
          case 'openDatabase':
            return {'id': 1};
          case 'execute':
            return null;
          case 'query':
            final sql = (call.arguments as Map)['sql'] as String;
            return sql.toLowerCase().contains('user_version')
                ? {
                    'columns': ['user_version'],
                    'rows': [
                      [1],
                    ],
                  }
                : {
                    'columns': ['id'],
                    'rows': [],
                  };
          case 'insert':
            writes++;
            return insert.future;
          default:
            throw UnsupportedError(call.method);
        }
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      bool? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              return TextButton(
                onPressed: () async {
                  result = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(builder: (_) => const CourseFormPage()),
                  );
                },
                child: const Text('Daftar'),
              );
            },
          ),
        ),
      );
      await tester.tap(find.text('Daftar'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'Matematika');
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(writes, 1);
      expect(
        tester.widget<TextFormField>(find.byType(TextFormField).first).enabled,
        false,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Tambah mata kuliah'), findsOneWidget);
      expect(result, isNull);
      insert.complete(1);
      await tester.pumpAndSettle();
      expect(find.text('Daftar'), findsOneWidget);
      expect(result, isTrue);
    },
  );
}
