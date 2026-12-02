import 'dart:async';

import 'package:flutter/material.dart';

import '../database/app_database.dart';
import '../models/tugas.dart';
import 'course_list_page.dart';
import 'dashboard_page.dart';
import 'task_list_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, this.onThemeChanged});

  final ValueChanged<Brightness>? onThemeChanged;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  final _database = AppDatabase.instance;
  late Future<List<Tugas>> _tasks;
  late final _transition = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
    value: 1,
  );
  late final _opacity = _transition
      .drive(CurveTween(curve: Curves.easeOutCubic))
      .drive(Tween(begin: 0.75, end: 1.0));
  int _selectedIndex = 0;
  DateTime _today = dateOnly(DateTime.now());
  Timer? _dayTimer;

  static const _titles = ['Beranda', 'Daftar Tugas', 'Mata Kuliah'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tasks = _database.listTasks();
    _database.changes.addListener(_reload);
    _refreshDay();
  }

  void _reload() => setState(() {
    _tasks = _database.listTasks();
  });

  void _refreshDay() {
    _dayTimer?.cancel();
    final now = DateTime.now();
    final today = dateOnly(now);
    if (_today != today) setState(() => _today = today);
    final midnight = DateTime(now.year, now.month, now.day + 1);
    _dayTimer = Timer(midnight.difference(now), _refreshDay);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshDay();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _database.changes.removeListener(_reload);
    _transition.dispose();
    _dayTimer?.cancel();
    super.dispose();
  }

  void _selectPage(int index) {
    if (_selectedIndex == index) return;
    setState(() => _selectedIndex = index);
    if (!MediaQuery.disableAnimationsOf(context)) _transition.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final dark = brightness == Brightness.dark;
    final isDashboard = _selectedIndex == 0;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: isDashboard ? null : AppBar(title: Text(_titles[_selectedIndex])),
      body: FadeTransition(
        opacity: MediaQuery.disableAnimationsOf(context)
            ? const AlwaysStoppedAnimation(1.0)
            : _opacity,
        child: IndexedStack(
          index: _selectedIndex,
          children: [
            DashboardPage(
              tasks: _tasks,
              today: _today,
              onOpenTasks: () => _selectPage(1),
              onRetry: _reload,
              themeAction: widget.onThemeChanged == null
                  ? null
                  : Tooltip(
                      message: dark ? 'Tema terang' : 'Tema gelap',
                      child: TextButton(
                        style: TextButton.styleFrom(
                          backgroundColor: colors.outlineVariant.withValues(
                            alpha: .45,
                          ),
                          foregroundColor: colors.onSurface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () =>
                            widget.onThemeChanged?.call(brightness),
                        child: Text(dark ? 'Terang' : 'Gelap'),
                      ),
                    ),
            ),
            TaskListPage(tasks: _tasks, today: _today, onRetry: _reload),
            const CourseListPage(),
          ],
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.outlineVariant)),
        ),
        child: Padding(
          padding: const EdgeInsets.only(top: 1),
          child: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: _selectPage,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.today_outlined),
                label: 'Beranda',
              ),
              NavigationDestination(
                icon: Icon(Icons.checklist),
                label: 'Tugas',
              ),
              NavigationDestination(
                icon: Icon(Icons.menu_book_outlined),
                label: 'Mata Kuliah',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
