import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pengingat_tugas_kuliah/database/app_database.dart';
import 'package:pengingat_tugas_kuliah/models/mata_kuliah.dart';
import 'package:pengingat_tugas_kuliah/pages/task_form_page.dart';
import 'package:pengingat_tugas_kuliah/theme/app_theme.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Halaman pemanggil yang mencatat hasil dari formulir tugas.
class _Pemanggil extends StatefulWidget {
  const _Pemanggil();

  @override
  State<_Pemanggil> createState() => _PemanggilState();
}

class _PemanggilState extends State<_Pemanggil> {
  bool? hasil;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Hasil: ${hasil ?? 'belum'}'),
            FilledButton(
              onPressed: () async {
                final saved = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => const TaskFormPage()),
                );
                if (mounted) {
                  setState(() => hasil = saved);
                }
              },
              child: const Text('Buka formulir'),
            ),
          ],
        ),
      ),
    );
  }
}

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  setUp(() async {
    await AppDatabase.resetForTest();
    final db = await AppDatabase.open(path: inMemoryDatabasePath);
    await db.insertMataKuliah(const MataKuliah(nama: 'Big Data'));
  });

  tearDown(() async {
    await AppDatabase.resetForTest();
  });

  testWidgets('simpan sukses menutup form dan mengembalikan true ke pemanggil', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(420, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light(), home: const _Pemanggil()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Buka formulir'));
    await tester.pumpAndSettle();
    expect(find.byType(TaskFormPage), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Apa yang perlu dikerjakan?'),
      'Laporan bab 3',
    );

    // Pilih tanggal hari ini.
    await tester.tap(find.widgetWithText(TextFormField, 'Pilih tanggal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    // Pilih mata kuliah.
    await tester.tap(find.byType(DropdownButton<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Big Data').last);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Simpan tugas'));
    await tester.pumpAndSettle();

    // Form harus benar-benar tertutup, bukan tertinggal di "Menyimpan...".
    expect(
      find.byType(TaskFormPage),
      findsNothing,
      reason: 'pop(true) yang sukses tidak boleh tertahan PopScope.',
    );
    expect(find.text('Menyimpan...'), findsNothing);

    // Pemanggil menerima true dan bisa memuat ulang datanya.
    expect(find.text('Hasil: true'), findsOneWidget);
    expect((await (await AppDatabase.open()).getAllTugas()).single.judul,
        'Laporan bab 3');
  });

  testWidgets('Back pengguna tetap terkunci selama penyimpanan berjalan', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(420, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light(), home: const _Pemanggil()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buka formulir'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Apa yang perlu dikerjakan?'),
      'Laporan bab 4',
    );
    await tester.tap(find.widgetWithText(TextFormField, 'Pilih tanggal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButton<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Big Data').last);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Simpan tugas'));
    await tester.pump();

    // Selama menyimpan, gestur Back sistem harus ditolak.
    final popScope = tester.widget<PopScope>(find.byType(PopScope));
    expect(popScope.canPop, isFalse);

    await tester.binding.handlePopRoute();
    await tester.pump();

    expect(
      find.byType(TaskFormPage),
      findsOneWidget,
      reason: 'Form tidak boleh tertutup di tengah penyimpanan.',
    );

    // Setelah selesai, form menutup sendiri dengan hasil true.
    await tester.pumpAndSettle();
    expect(find.text('Hasil: true'), findsOneWidget);
  });
}
