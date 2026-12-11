import 'package:flutter/material.dart';

import '../models/tugas.dart';

Future<bool> confirmDeleteTugas(BuildContext context, Tugas tugas) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('Hapus tugas?'),
        content: Text(
          'Tugas "${tugas.judul}" akan dihapus dan tidak bisa dikembalikan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      );
    },
  );
  return confirmed == true;
}
