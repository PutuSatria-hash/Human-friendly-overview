import 'package:flutter/material.dart';

import '../models/tanda_tugas.dart';
import '../models/tanggal.dart';
import '../models/tugas.dart';
import '../theme/app_theme.dart';

class TaskTimeline extends StatelessWidget {
  const TaskTimeline({
    super.key,
    required this.tasks,
    required this.onToggle,
    required this.onOpen,
    this.emptyText = 'Belum ada tugas pada tampilan ini.',
  });

  final List<Tugas> tasks;
  final ValueChanged<Tugas> onToggle;
  final ValueChanged<Tugas> onOpen;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    if (tasks.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Text(
          emptyText,
          textAlign: TextAlign.center,
          style: TextStyle(color: context.colors.muted),
        ),
      );
    }
    return Column(
      children: [
        for (var index = 0; index < tasks.length; index++)
          _TaskRow(
            tugas: tasks[index],
            first: index == 0,
            last: index == tasks.length - 1,
            onToggle: () => onToggle(tasks[index]),
            onOpen: () => onOpen(tasks[index]),
          ),
      ],
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({
    required this.tugas,
    required this.first,
    required this.last,
    required this.onToggle,
    required this.onOpen,
  });

  final Tugas tugas;
  final bool first;
  final bool last;
  final VoidCallback onToggle;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final priority = colors.priorityColors(tugas.prioritas);
    final now = DateTime.now();
    final tanda = tandaTugas(tugas, now);
    final mark = warnaTanda(tanda);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 48,
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formatJam(tugas.batasWaktu),
                    style: TextStyle(color: colors.text, fontSize: 12),
                  ),
                  Text(
                    formatTanggalSingkat(tugas.batasWaktu),
                    style: TextStyle(color: colors.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: 16,
            child: Column(
              children: [
                Container(
                  width: 1,
                  height: 16,
                  color: first ? Colors.transparent : colors.accentSoft,
                ),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: tugas.selesai ? colors.accentSoft : colors.canvas,
                    border: Border.all(color: colors.accentSoft),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Expanded(
                  child: Container(
                    width: 1,
                    color: last ? Colors.transparent : colors.accentSoft,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Material(
                color: colors.card,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(
                    color: mark ?? colors.line,
                    width: mark == null ? 1 : 2,
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: onOpen,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(4, 6, 10, 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: tugas.selesai
                              ? 'Tandai belum selesai, ${tugas.judul}'
                              : 'Tandai selesai, ${tugas.judul}',
                          onPressed: onToggle,
                          icon: Icon(
                            tugas.selesai
                                ? Icons.check_box
                                : Icons.check_box_outline_blank,
                            color: colors.accentSoft,
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tugas.judul,
                                  style: TextStyle(
                                    color: tugas.selesai
                                        ? colors.muted
                                        : colors.text,
                                    fontSize: 14,
                                    decoration: tugas.selesai
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    if (labelTanda(tanda, tugas, now)
                                        case final label?)
                                      _Chip(
                                        label: label,
                                        background: warnaTanda(tanda) ==
                                                Colors.red
                                            ? Colors.red.shade50
                                            : Colors.orange.shade50,
                                        foreground: warnaTanda(tanda) ==
                                                Colors.red
                                            ? Colors.red.shade900
                                            : Colors.orange.shade900,
                                      ),
                                    _Chip(
                                      label: tugas.prioritas.label,
                                      background: priority.$1,
                                      foreground: priority.$2,
                                    ),
                                    if (tugas.namaMataKuliah.isNotEmpty)
                                      _Chip(
                                        label: tugas.namaMataKuliah,
                                        background: colors.chip,
                                        foreground: colors.muted,
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(label, style: TextStyle(color: foreground, fontSize: 11)),
    );
  }
}

class SegmentTabs extends StatelessWidget {
  const SegmentTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelected,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      height: 50,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colors.line),
      ),
      child: Row(
        children: [
          for (var index = 0; index < labels.length; index++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Material(
                  color: index == selected ? colors.accent : colors.control,
                  borderRadius: BorderRadius.circular(9),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(9),
                    onTap: () => onSelected(index),
                    child: Center(
                      child: Text(
                        labels[index],
                        style: TextStyle(
                          color: index == selected
                              ? colors.onAccent
                              : colors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
