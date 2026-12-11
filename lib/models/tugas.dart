import 'tanggal.dart';

enum Prioritas {
  rendah('Rendah'),
  sedang('Sedang'),
  tinggi('Tinggi');

  const Prioritas(this.label);

  final String label;

  static Prioritas fromLabel(String value) {
    return Prioritas.values.firstWhere((item) => item.label == value);
  }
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
    this.namaMataKuliah = '',
  });

  final int? id;
  final int mataKuliahId;
  final String judul;
  final String deskripsi;
  final DateTime batasWaktu;
  final Prioritas prioritas;
  final bool selesai;
  final String namaMataKuliah;

  Tugas copyWith({
    int? id,
    int? mataKuliahId,
    String? judul,
    String? deskripsi,
    DateTime? batasWaktu,
    Prioritas? prioritas,
    bool? selesai,
    String? namaMataKuliah,
  }) {
    return Tugas(
      id: id ?? this.id,
      mataKuliahId: mataKuliahId ?? this.mataKuliahId,
      judul: judul ?? this.judul,
      deskripsi: deskripsi ?? this.deskripsi,
      batasWaktu: batasWaktu ?? this.batasWaktu,
      prioritas: prioritas ?? this.prioritas,
      selesai: selesai ?? this.selesai,
      namaMataKuliah: namaMataKuliah ?? this.namaMataKuliah,
    );
  }

  Map<String, Object?> toRow() {
    return {
      'mata_kuliah_id': mataKuliahId,
      'judul': judul.trim(),
      'deskripsi': deskripsi.trim(),
      'batas_waktu': formatDateTime(batasWaktu),
      'prioritas': prioritas.label,
      'selesai': selesai ? 1 : 0,
    };
  }

  factory Tugas.fromMap(Map<String, Object?> map) {
    return Tugas(
      id: map['id'] as int?,
      mataKuliahId: map['mata_kuliah_id'] as int,
      judul: map['judul'] as String,
      deskripsi: (map['deskripsi'] as String?) ?? '',
      batasWaktu: parseStoredDate(map['batas_waktu'] as String),
      prioritas: Prioritas.fromLabel(map['prioritas'] as String),
      selesai: (map['selesai'] as int? ?? 0) == 1,
      namaMataKuliah: (map['nama_mata_kuliah'] as String?) ?? '',
    );
  }
}
