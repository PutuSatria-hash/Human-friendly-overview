import 'package:flutter/material.dart';

import '../app_model.dart';
import '../database/app_database.dart';
import '../models/tanggal.dart';
import '../models/tugas.dart';
import '../services/task_reminder.dart';
import '../theme/app_theme.dart';
import '../widgets/task_timeline.dart';
import 'task_detail_page.dart';

class TodayPage extends StatefulWidget {
  const TodayPage({super.key});

  @override
  State<TodayPage> createState() => TodayPageState();
}

class TodayPageState extends State<TodayPage> {
  List<Tugas> _tasks = [];
  bool _loading = true;
  int _filter = 0;

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    final tasks = await (await AppDatabase.open()).getAllTugas();
    if (!mounted) {
      return;
    }
    tasks.sort((a, b) => a.batasWaktu.compareTo(b.batasWaktu));
    setState(() {
      _tasks = tasks;
      _loading = false;
    });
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
    final done = _tasks.where((item) => item.selesai).length;
    final total = _tasks.length;
    final percent = total == 0 ? 0 : ((done / total) * 100).round();
    final model = AppModelScope.of(context);
    final visible = _visible;
    final today = DateTime.now();

    return _loading
        ? const Center(child: CircularProgressIndicator())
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
                  ],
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
