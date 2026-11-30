class MataKuliah {
  const MataKuliah({
    this.id,
    required this.nama,
    this.dosen = '',
    this.hariKuliah = '',
  });

  final int? id;
  final String nama;
  final String dosen;
  final String hariKuliah;

  factory MataKuliah.fromMap(Map<String, Object?> map) {
    return MataKuliah(
      id: map['id'] as int,
      nama: map['nama'] as String,
      dosen: (map['dosen'] as String?) ?? '',
      hariKuliah: (map['hari_kuliah'] as String?) ?? '',
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'nama': nama.trim(),
      'dosen': dosen.trim(),
      'hari_kuliah': hariKuliah.trim(),
    };
  }
}
