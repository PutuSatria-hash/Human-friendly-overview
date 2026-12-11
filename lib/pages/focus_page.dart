import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class FocusPage extends StatefulWidget {
  const FocusPage({super.key, required this.judul});

  final String judul;

  @override
  State<FocusPage> createState() => _FocusPageState();
}

class _FocusPageState extends State<FocusPage> {
  static const _focusSeconds = 25 * 60;
  static const _breakSeconds = 5 * 60;

  bool _breakMode = false;
  bool _running = false;
  int _remaining = _focusSeconds;
  int _sessions = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _toggle() {
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
      return;
    }
    setState(() => _running = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_remaining <= 1) {
        _finishPhase();
        return;
      }
      setState(() => _remaining -= 1);
    });
  }

  void _finishPhase() {
    _timer?.cancel();
    setState(() {
      if (!_breakMode && _sessions < 4) {
        _sessions += 1;
      }
      _breakMode = !_breakMode;
      _remaining = _breakMode ? _breakSeconds : _focusSeconds;
      _running = false;
    });
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _running = false;
      _breakMode = false;
      _remaining = _focusSeconds;
    });
  }

  String get _clock {
    final minutes = (_remaining ~/ 60).toString().padLeft(2, '0');
    final seconds = (_remaining % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      backgroundColor: colors.canvas,
      appBar: AppBar(
        backgroundColor: colors.canvas,
        foregroundColor: colors.text,
        elevation: 0,
        title: const Text('Fokus'),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Fokus')),
                ButtonSegment(value: true, label: Text('Istirahat')),
              ],
              selected: {_breakMode},
              onSelectionChanged: _running
                  ? null
                  : (value) {
                      setState(() {
                        _breakMode = value.first;
                        _remaining = _breakMode ? _breakSeconds : _focusSeconds;
                      });
                    },
            ),
            const SizedBox(height: 28),
            Text(
              'Tugas saat ini',
              style: TextStyle(color: colors.muted, fontSize: 13),
            ),
            const SizedBox(height: 4),
            Text(widget.judul, style: TextStyle(color: colors.text, fontSize: 18)),
            const Spacer(),
            Text(
              _clock,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.text, fontSize: 64, fontWeight: FontWeight.w300),
            ),
            const Spacer(),
            FilledButton(onPressed: _toggle, child: Text(_running ? 'Jeda' : 'Mulai')),
            const SizedBox(height: 10),
            OutlinedButton(onPressed: _reset, child: const Text('Atur ulang')),
            const SizedBox(height: 20),
            Text(
              'Sesi fokus',
              style: TextStyle(color: colors.muted, fontSize: 13),
            ),
            const SizedBox(height: 4),
            Text(
              '$_sessions dari 4 sesi selesai',
              style: TextStyle(color: colors.text, fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }
}
