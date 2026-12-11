import 'package:flutter/material.dart';

import 'tanggal.dart';
import 'tugas.dart';

enum TandaTugas { biasa, besok, terlambat }

TandaTugas tandaTugas(Tugas tugas, DateTime sekarang) {
  if (tugas.selesai) {
    return TandaTugas.biasa;
  }
  if (tugas.batasWaktu.isBefore(sekarang)) {
    return TandaTugas.terlambat;
  }
  final besok = dateOnly(sekarang).add(const Duration(days: 1));
  if (isSameDay(dateOnly(tugas.batasWaktu), besok)) {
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

bool tugasTerlambat(Tugas tugas, DateTime sekarang) {
  return !tugas.selesai && tugas.batasWaktu.isBefore(sekarang);
}
