import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pengingat_tugas_kuliah/models/tanda_tugas.dart';
import 'package:pengingat_tugas_kuliah/models/tugas.dart';
import 'package:pengingat_tugas_kuliah/services/task_reminder.dart';

Tugas _tugas(DateTime batas, {bool selesai = false}) {
  return Tugas(
    mataKuliahId: 1,
    judul: 'Uji',
    batasWaktu: batas,
    prioritas: Prioritas.sedang,
    selesai: selesai,
  );
}

void main() {
  group('penanda sisa waktu', () {
    final sekarang = DateTime(2026, 12, 11, 14);

    test('tenggat hari ini sebelum tenggat diberi tanda oranye', () {
      final tugas = _tugas(DateTime(2026, 12, 11, 20));
      expect(tandaTugas(tugas, sekarang), TandaTugas.besok);
      expect(warnaTanda(TandaTugas.besok), Colors.orange);
      expect(labelTanda(TandaTugas.besok, tugas, sekarang), 'Hari ini');
    });

    test('tenggat besok tetap oranye dengan label Besok', () {
      final tugas = _tugas(DateTime(2026, 12, 12, 9));
      expect(tandaTugas(tugas, sekarang), TandaTugas.besok);
      expect(labelTanda(TandaTugas.besok, tugas, sekarang), 'Besok');
    });

    test('tenggat lebih dari 24 jam lagi tidak bertanda', () {
      final tugas = _tugas(DateTime(2026, 12, 14, 9));
      expect(tandaTugas(tugas, sekarang), TandaTugas.biasa);
      expect(warnaTanda(TandaTugas.biasa), isNull);
      expect(labelTanda(TandaTugas.biasa, tugas, sekarang), isNull);
    });

    test('tenggat lewat tetap merah dan berlabel Terlambat', () {
      final tugas = _tugas(DateTime(2026, 12, 11, 9));
      expect(tandaTugas(tugas, sekarang), TandaTugas.terlambat);
      expect(warnaTanda(TandaTugas.terlambat), Colors.red);
      expect(labelTanda(TandaTugas.terlambat, tugas, sekarang), 'Terlambat');
    });

    test('tugas selesai tidak pernah bertanda', () {
      final tugas = _tugas(DateTime(2026, 12, 11, 9), selesai: true);
      expect(tandaTugas(tugas, sekarang), TandaTugas.biasa);
      expect(labelTanda(TandaTugas.biasa, tugas, sekarang), isNull);
    });
  });

  group('zona waktu pengingat', () {
    test('offset perangkat memilih zona Indonesia yang benar', () {
      expect(zonaWaktuUntukOffset(const Duration(hours: 7)), 'Asia/Jakarta');
      expect(zonaWaktuUntukOffset(const Duration(hours: 8)), 'Asia/Makassar');
      expect(zonaWaktuUntukOffset(const Duration(hours: 9)), 'Asia/Jayapura');
    });

    test('offset di luar Indonesia tidak membuat pengingat gagal', () {
      // Jakarta tetap dipakai sebagai cadangan, bukan zona yang salah tanpa
      // peringatan, karena reminder hanya bergantung pada jam lokal.
      expect(zonaWaktuUntukOffset(const Duration(hours: 0)), 'Asia/Jakarta');
      expect(zonaWaktuUntukOffset(const Duration(hours: 5)), 'Asia/Jakarta');
    });
  });
}
