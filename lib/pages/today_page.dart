import 'package:flutter/material.dart';

import '../app_model.dart';
import '../database/app_database.dart';
import '../models/tanda_tugas.dart';
import '../models/tanggal.dart';
import '../models/tugas.dart';
import '../services/task_reminder.dart';
import '../theme/app_theme.dart';
import '../widgets/task_timeline.dart';
import 'task_detail_page.dart';

class TodayPage extends StatefulWidget {
  const TodayPage({super.key, this.muatTugas});

  /// Hanya untuk pengujian: ganti cara memuat tugas dari database.
  @visibleForTesting
  final Future<List<Tugas>> Function()? muatTugas;

  @override
  State<TodayPage> createState() => TodayPageState();
}

class TodayPageState extends State<TodayPage> {
  List<Tugas> _tasks = [];
  bool _loading = true;
  int _filter = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    if (mounted) {
      setState(() {
        _loading = _tasks.isEmpty;
        _error = null;
      });
    }
    try {
      final tasks = await (widget.muatTugas ??
          () async => (await AppDatabase.open()).getAllTugas())();
      if (!mounted) {
        return;
      }
      tasks.sort((a, b) => a.batasWaktu.compareTo(b.batasWaktu));
      setState(() {
        _tasks = tasks;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _error = 'Ringkasan tugas gagal dimuat.';
      });
    }
  }

  List<Tugas> get _visible {
    final today = dateOnly(DateTime.now());
    return [
      for (final tugas in _tasks)
        if (_matches(tugas, today)) tugas,
    ];
  }

  bool _matches(Tugas tugas, DateTime today) {
    final day = dateOnly(tugas.batasWaktu);
    return switch (_filter) {
      1 => !tugas.selesai && day.isAfter(today),
      2 => tugas.selesai,
      _ => isSameDay(day, today) || (!tugas.selesai && day.isBefore(today)),
    };
  }

  Future<void> _toggle(Tugas tugas) async {
    final id = tugas.id;
    if (id == null) {
      return;
    }
    final updated = tugas.copyWith(selesai: !tugas.selesai);
    setState(() {
      _tasks = [
        for (final item in _tasks)
          if (item.id == id) updated else item,
      ];
    });
    try {
      await (await AppDatabase.open()).updateTugas(updated);
      await TaskReminder.sync(updated);
    } catch (_) {
      if (!mounted) {
        return;
      }
      await reload();
    }
  }

  Future<void> _open(Tugas tugas) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => TaskDetailPage(tugas: tugas)),
    );
    await reload();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final today = DateTime.now();
    final done = _tasks.where((item) => item.selesai).length;
    final total = _tasks.length;
    final unfinished = _tasks.where((item) => !item.selesai).toList()
      ..sort((a, b) => a.batasWaktu.compareTo(b.batasWaktu));
    final overdue = unfinished.where((item) => tugasTerlambat(item, today)).length;
    final nearest = unfinished.take(3).toList();
    final percent = total == 0 ? 0 : ((done / total) * 100).round();
    final model = AppModelScope.of(context);
    final visible = _visible;

    return _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error!, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: reload,
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
          )
        : ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: colors.accent,
                    child: const Text(
                      'RK',
                      style: TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Agenda Semester',
                          style: TextStyle(color: colors.muted, fontSize: 12),
                        ),
                        Text(
                          'Ruang Kuliah',
                          style: TextStyle(color: colors.text, fontSize: 16),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: model.dark ? 'Terang' : 'Gelap',
                    onPressed: model.toggleTheme,
                    icon: Icon(
                      model.dark ? Icons.light_mode : Icons.dark_mode,
                      color: colors.text,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$done/$total',
                      style: TextStyle(color: colors.text, fontSize: 22),
                    ),
                    Text(
                      'Progres tugas',
                      style: TextStyle(color: colors.muted, fontSize: 13),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        minHeight: 8,
                        value: total == 0 ? 0 : done / total,
                        backgroundColor: colors.track,
                        color: colors.accent,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$percent% selesai · $done dari $total tugas',
                      style: TextStyle(color: colors.muted, fontSize: 12),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Belum selesai: ${unfinished.length}',
                      style: TextStyle(color: colors.text, fontSize: 14),
                    ),
                    Text(
                      'Terlambat: $overdue',
                      style: TextStyle(
                        color: overdue == 0 ? colors.muted : Colors.red,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Tenggat terdekat',
                style: TextStyle(color: colors.text, fontSize: 16),
              ),
              Text(
                // Daftar ini memuat tiga tugas belum selesai paling awal,
                // termasuk yang sudah lewat tenggat, supaya yang terlambat
                // tidak tenggelam di bawah.
                nearest.any((item) => tugasTerlambat(item, today))
                    ? 'Tiga tugas belum selesai paling awal, termasuk yang terlambat.'
                    : 'Tiga tugas belum selesai paling awal.',
                style: TextStyle(color: colors.muted, fontSize: 12),
              ),
              const SizedBox(height: 8),
              if (nearest.isEmpty)
                Text(
                  total == 0
                      ? 'Belum ada tugas. Tekan tombol + untuk menambah.'
                      : 'Semua tugas sudah selesai. Kerja bagus.',
                  style: TextStyle(color: colors.muted, fontSize: 13),
                )
              else
                for (final tugas in nearest)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: colors.card,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: BorderSide(
                          color: warnaTanda(tandaTugas(tugas, today)) ??
                              colors.line,
                        ),
                      ),
                      child: ListTile(
                        title: Text(
                          tugas.judul,
                          style: TextStyle(color: colors.text),
                        ),
                        subtitle: Text(
                          '${tugas.namaMataKuliah} · ${formatTanggal(tugas.batasWaktu)}',
                          style: TextStyle(color: colors.muted, fontSize: 12),
                        ),
                        onTap: () => _open(tugas),
                      ),
                    ),
                  ),
              const SizedBox(height: 16),
              SegmentTabs(
                labels: const ['Hari ini', 'Mendatang', 'Selesai'],
                selected: _filter,
                onSelected: (index) => setState(() => _filter = index),
              ),
              const SizedBox(height: 16),
              Text(
                formatHariTanggal(today),
                style: TextStyle(color: colors.text, fontSize: 16),
              ),
              Text(
                '${visible.length} tugas',
                style: TextStyle(color: colors.muted, fontSize: 13),
              ),
              const SizedBox(height: 8),
              TaskTimeline(
                tasks: visible,
                onToggle: _toggle,
                onOpen: _open,
              ),
            ],
          );
  }
}
