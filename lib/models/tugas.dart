enum Prioritas {
  rendah('Rendah'),
  sedang('Sedang'),
  tinggi('Tinggi');

  const Prioritas(this.label);
  final String label;
}

enum StatusTugas {
  aktif(''),
  besok('Besok'),
  terlambat('Terlambat'),
  selesai('Selesai');

  const StatusTugas(this.label);
  final String label;
}

enum FilterTugas {
  semua('Semua'),
  belumSelesai('Belum Selesai'),
  selesai('Selesai'),
  terlambat('Terlambat');

  const FilterTugas(this.label);
  final String label;

  bool matches(Tugas task, DateTime today) => switch (this) {
    semua => true,
    belumSelesai => !task.selesai,
    selesai => task.selesai,
    terlambat => task.status(today) == StatusTugas.terlambat,
  };
}

DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

String formatDeadline(DateTime date, {bool includeYear = true}) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  final shortDate = '${date.day} ${months[date.month - 1]}';
  return includeYear ? '$shortDate ${date.year}' : shortDate;
}

String _storedDate(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

class Tugas {
  const Tugas({
    this.id,
    required this.mataKuliahId,
    required this.judul,
    this.deskripsi = '',
    required this.batasWaktu,
    required this.prioritas,
    this.selesai = false,
    this.namaMataKuliah,
  });

  final int? id;
  final int mataKuliahId;
  final String judul;
  final String deskripsi;
  final DateTime batasWaktu;
  final Prioritas prioritas;
  final bool selesai;
  final String? namaMataKuliah;

  factory Tugas.fromMap(Map<String, Object?> row) => Tugas(
    id: row['id'] as int,
    mataKuliahId: row['mata_kuliah_id'] as int,
    judul: row['judul'] as String,
    deskripsi: row['deskripsi'] as String? ?? '',
    batasWaktu: dateOnly(DateTime.parse(row['batas_waktu'] as String)),
    prioritas: Prioritas.values.firstWhere(
      (item) => item.name == (row['prioritas'] as String).trim().toLowerCase(),
      orElse: () => Prioritas.sedang,
    ),
    selesai: row['selesai'] == 1,
    namaMataKuliah: row['nama_mata_kuliah'] as String?,
  );

  Map<String, Object?> toMap() => {
    'mata_kuliah_id': mataKuliahId,
    'judul': judul.trim(),
    'deskripsi': deskripsi.trim(),
    'batas_waktu': _storedDate(batasWaktu),
    'prioritas': prioritas.name,
    'selesai': selesai ? 1 : 0,
  };

  StatusTugas status(DateTime today) {
    if (selesai) return StatusTugas.selesai;
    final deadline = dateOnly(batasWaktu);
    if (deadline.isBefore(dateOnly(today))) return StatusTugas.terlambat;
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    return deadline == tomorrow ? StatusTugas.besok : StatusTugas.aktif;
  }
}
