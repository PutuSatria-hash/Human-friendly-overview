import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import 'course_list_page.dart';
import 'task_form_page.dart';
import 'task_list_page.dart';
import 'today_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;
  final _todayKey = GlobalKey<TodayPageState>();
  final _taskListKey = GlobalKey<TaskListPageState>();
  final _courseKey = GlobalKey<CourseListPageState>();

  Future<void> _addTask() async {
    final saved = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => const TaskFormPage()));
    if (!mounted || saved != true) {
      return;
    }
    await _todayKey.currentState?.reload();
    await _taskListKey.currentState?.reload();
  }

  Future<void> _addCourse() async {
    await _courseKey.currentState?.openForm();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final overlay = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: colors.dark ? Brightness.light : Brightness.dark,
      systemNavigationBarColor: colors.nav,
      systemNavigationBarIconBrightness: colors.dark
          ? Brightness.light
          : Brightness.dark,
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: Scaffold(
        backgroundColor: colors.canvas,
        appBar: _selectedIndex == 2
            ? AppBar(
                backgroundColor: colors.canvas,
                foregroundColor: colors.text,
                systemOverlayStyle: overlay,
                title: const Text('Mata Kuliah'),
              )
            : null,
        body: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: _selectedIndex,
            children: [
              TodayPage(key: _todayKey),
              TaskListPage(key: _taskListKey),
              CourseListPage(key: _courseKey),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton(
          tooltip: _selectedIndex == 2 ? 'Tambah mata kuliah' : 'Tambah tugas',
          onPressed: _selectedIndex == 2 ? _addCourse : _addTask,
          child: const Icon(Icons.add),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) {
            setState(() => _selectedIndex = index);
            if (index == 0) {
              _todayKey.currentState?.reload();
            } else if (index == 1) {
              _taskListKey.currentState?.reload();
            } else {
              _courseKey.currentState?.reload();
            }
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              label: 'Beranda',
            ),
            NavigationDestination(icon: Icon(Icons.checklist), label: 'Tugas'),
            NavigationDestination(
              icon: Icon(Icons.school_outlined),
              label: 'Mata Kuliah',
            ),
          ],
        ),
      ),
    );
  }
}
