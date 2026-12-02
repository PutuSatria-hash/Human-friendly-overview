import 'package:flutter/material.dart';

import '../database/app_database.dart';

class TaskSearchPage extends StatefulWidget {
  const TaskSearchPage({super.key});

  @override
  State<TaskSearchPage> createState() => _TaskSearchPageState();
}

class _TaskSearchPageState extends State<TaskSearchPage> {
  Future<List<({String title, String course})>>? _results;
  String _term = '';

  void _search(String input) {
    final term = input.trim();
    if (term == _term) return;
    setState(() {
      _term = term;
      _results = term.isEmpty
          ? null
          : AppDatabase.instance.searchTaskTitles(term);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cari judul tugas')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Judul tugas',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: _search,
            ),
          ),
          Expanded(
            child: _results == null
                ? const Center(child: Text('Ketik sebagian judul tugas.'))
                : FutureBuilder(
                    future: _results,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapshot.hasError) {
                        return Center(
                          child: TextButton(
                            onPressed: () => setState(() {
                              _results = AppDatabase.instance.searchTaskTitles(
                                _term,
                              );
                            }),
                            child: const Text('Pencarian gagal. Coba lagi'),
                          ),
                        );
                      }
                      final rows = snapshot.requireData;
                      if (rows.isEmpty) {
                        return const Center(
                          child: Text('Tidak ada judul tugas yang cocok.'),
                        );
                      }
                      return ListView.builder(
                        itemCount: rows.length,
                        itemBuilder: (context, index) => ListTile(
                          title: Text(rows[index].title),
                          subtitle: Text(rows[index].course),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
