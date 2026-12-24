import 'package:flutter/material.dart';

import 'tanggal.dart';
import 'tugas.dart';

enum TandaTugas { biasa, besok, terlambat }

/// Sisa waktu satu hari (24 jam) atau kurang, termasuk yang jatuh tempo hari ini.
const sisaSehari = Duration(hours: 24);

TandaTugas tandaTugas(Tugas tugas, DateTime sekarang) {
  if (tugas.selesai) {
    return TandaTugas.biasa;
  }
  if (tugas.batasWaktu.isBefore(sekarang)) {
    return TandaTugas.terlambat;
  }
  if (tugas.batasWaktu.difference(sekarang) <= sisaSehari) {
    return TandaTugas.besok;
  }
  return TandaTugas.biasa;
}

Color? warnaTanda(TandaTugas tanda) {
  return switch (tanda) {
    TandaTugas.terlambat => Colors.red,
    TandaTugas.besok => Colors.orange,
    TandaTugas.biasa => null,
  };
}

/// Label singkat untuk penanda sisa waktu, dipakai di kartu tugas.
String? labelTanda(TandaTugas tanda, Tugas tugas, DateTime sekarang) {
  return switch (tanda) {
    TandaTugas.terlambat => 'Terlambat',
    TandaTugas.besok => isSameDay(dateOnly(tugas.batasWaktu), dateOnly(sekarang))
        ? 'Hari ini'
        : 'Besok',
    TandaTugas.biasa => null,
  };
}

bool tugasTerlambat(Tugas tugas, DateTime sekarang) {
  return !tugas.selesai && tugas.batasWaktu.isBefore(sekarang);
}
