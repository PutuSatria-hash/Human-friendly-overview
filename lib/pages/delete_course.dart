import 'package:flutter/material.dart';

import '../database/app_database.dart';
import '../models/mata_kuliah.dart';

/// Asks first, then refuses when the course still has tasks.
Future<bool> deleteCourseWithRules(
  BuildContext context,
  MataKuliah course,
) async {
  final id = course.id;
  if (id == null) return false;
  final agreed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('Hapus mata kuliah?'),
        content: Text('Hapus "${course.nama}"? Tindakan ini tidak bisa dibatalkan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      );
    },
  );
  if (agreed != true || !context.mounted) return false;
  final reason = await AppDatabase.instance.deleteCourse(id);
  if (!context.mounted) return false;
  if (reason != null) {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Tidak bisa dihapus'),
          content: Text(reason),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Mengerti'),
            ),
          ],
        );
      },
    );
    return false;
  }
  return true;
}
