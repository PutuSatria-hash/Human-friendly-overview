import 'package:flutter/material.dart';

import '../database/app_database.dart';
import '../models/tanda_tugas.dart';
import '../models/tanggal.dart';
import '../models/tugas.dart';
import '../services/task_reminder.dart';
import '../theme/app_theme.dart';
import '../widgets/delete_task_dialog.dart';
import 'task_detail_page.dart';
import 'task_form_page.dart';

class TaskListPage extends StatefulWidget {
  const TaskListPage({super.key});

  @override
  State<TaskListPage> createState() => TaskListPageState();
}

class TaskListPageState extends State<TaskListPage> {
  List<Tugas> _tasks = [];
  bool _loading = true;
  String? _error;
  String _query = '';
  int _filter = 0;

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
      final tasks = await (await AppDatabase.open()).getAllTugas();
      if (!mounted) {
        return;
      }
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
        _error = 'Daftar tugas gagal dimuat.';
      });
    }
  }

  List<Tugas> get _visible {
    final now = DateTime.now();
    final query = _query.trim().toLowerCase();
    final items = [
      for (final tugas in _tasks)
        if (_matches(tugas, now) &&
            (query.isEmpty || tugas.judul.toLowerCase().contains(query)))
          tugas,
    ];
    items.sort((a, b) => a.batasWaktu.compareTo(b.batasWaktu));
    return items;
  }

  bool _matches(Tugas tugas, DateTime now) {
    return switch (_filter) {
      1 => !tugas.selesai,
      2 => tugas.selesai,
      3 => tugasTerlambat(tugas, now),
      _ => true,
    };
  }

  Future<void> _setSelesai(Tugas tugas, bool selesai) async {
    final id = tugas.id;
    if (id == null) {
      return;
    }
    final updated = tugas.copyWith(selesai: selesai);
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Status tugas gagal disimpan.')),
      );
      await reload();
    }
  }

  Future<void> _edit(Tugas tugas) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => TaskFormPage(tugas: tugas)),
    );
    if (saved == true) {
      await reload();
    }
  }

  Future<void> _delete(Tugas tugas) async {
    final id = tugas.id;
    if (id == null) {
      return;
    }
    final confirmed = await confirmDeleteTugas(context, tugas);
    if (!confirmed || !mounted) {
      return;
    }
    try {
      await (await AppDatabase.open()).deleteTugas(id);
      await TaskReminder.cancel(id);
      await reload();
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tugas gagal dihapus.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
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
      );
    }
    final visible = _visible;
    final colors = context.colors;
    final emptyText = _tasks.isEmpty
        ? 'Belum ada tugas. Tekan tombol + untuk menambah.'
        : _query.trim().isEmpty
        ? 'Tidak ada tugas untuk filter ini.'
        : 'Tidak ada tugas dengan judul itu.';
    return Material(
      color: colors.canvas,
      child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Cari judul tugas',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: (value) => setState(() => _query = value),
          ),
        ),
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            children: [
              for (final (index, label) in const [
                (0, 'Semua'),
                (1, 'Belum Selesai'),
                (2, 'Selesai'),
                (3, 'Terlambat'),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(label),
                    selected: _filter == index,
                    onSelected: (_) => setState(() => _filter = index),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
      onRefresh: reload,
      child: visible.isEmpty
          ? ListView(
              children: [
                const SizedBox(height: 80),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    emptyText,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.only(top: 8, bottom: 96),
              itemCount: visible.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final tugas = visible[index];
                final subtitle = [
                  if (tugas.namaMataKuliah.isNotEmpty) tugas.namaMataKuliah,
                  formatTanggal(tugas.batasWaktu),
                  tugas.prioritas.label,
                ].join(' · ');
                final mark = warnaTanda(tandaTugas(tugas, DateTime.now()));
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: Material(
                    color: mark == null ? colors.card : mark.withValues(alpha: 0.14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(color: mark ?? colors.line, width: mark == null ? 1 : 2),
                    ),
                    child: Row(
                    children: [
                      Checkbox(
                        value: tugas.selesai,
                        semanticLabel: tugas.selesai
                            ? 'Tandai belum selesai, ${tugas.judul}'
                            : 'Tandai selesai, ${tugas.judul}',
                        onChanged: (value) =>
                            _setSelesai(tugas, value ?? false),
                      ),
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => TaskDetailPage(tugas: tugas),
                              ),
                            );
                            await reload();
                          },
                          child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tugas.judul,
                              style: TextStyle(
                                color: colors.text,
                                decoration: tugas.selesai
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            Text(
                              subtitle,
                              style: TextStyle(color: colors.muted, fontSize: 12),
                            ),
                          ],
                        ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Ubah',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _edit(tugas),
                      ),
                      IconButton(
                        tooltip: 'Hapus',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _delete(tugas),
                      ),
                    ],
                    ),
                  ),
                );
              },
            ),
      ),
        ),
      ],
      ),
    );
  }
}
