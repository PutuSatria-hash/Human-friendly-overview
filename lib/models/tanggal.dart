DateTime dateOnly(DateTime value) {
  return DateTime(value.year, value.month, value.day);
}

String formatDateOnly(DateTime value) {
  final day = dateOnly(value);
  final month = day.month.toString().padLeft(2, '0');
  final date = day.day.toString().padLeft(2, '0');
  return '${day.year}-$month-$date';
}

DateTime parseDateOnly(String value) {
  final parts = value.split('-');
  if (parts.length != 3) {
    throw FormatException('Tanggal tidak valid: $value');
  }
  return DateTime(
    int.parse(parts[0]),
    int.parse(parts[1]),
    int.parse(parts[2]),
  );
}

String formatDateTime(DateTime value) {
  final hour = value.hour.toString().padLeft(2, '0');
  final minute = value.minute.toString().padLeft(2, '0');
  return '${formatDateOnly(value)} $hour:$minute';
}

DateTime parseStoredDate(String value) {
  final pieces = value.trim().split(' ');
  final date = parseDateOnly(pieces.first);
  if (pieces.length < 2 || !pieces[1].contains(':')) {
    return date;
  }
  final clock = pieces[1].split(':');
  return DateTime(
    date.year,
    date.month,
    date.day,
    int.parse(clock[0]),
    int.parse(clock[1]),
  );
}

bool isSameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

String formatJam(DateTime value) {
  final hour = value.hour.toString().padLeft(2, '0');
  final minute = value.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

String formatTanggalSingkat(DateTime value) {
  const bulan = [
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
  return '${value.day} ${bulan[value.month - 1]}';
}

String formatHariTanggal(DateTime value) {
  const hari = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];
  const bulan = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  return '${hari[value.weekday - 1]}, ${value.day} ${bulan[value.month - 1]}';
}

String formatBulanTahun(DateTime value) {
  const bulan = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  return '${bulan[value.month - 1]} ${value.year}';
}

String formatTanggal(DateTime value) {
  const bulan = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  final day = dateOnly(value);
  return '${day.day} ${bulan[day.month - 1]} ${day.year}';
}
