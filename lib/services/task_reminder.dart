import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../database/app_database.dart';
import '../models/tanggal.dart';
import '../models/tugas.dart';

const reminderHour = 8;

/// Nama zona waktu untuk penjadwalan pengingat.
///
/// Android tidak memberikan nama zona IANA ke Dart, jadi selisih UTC perangkat
/// dipakai untuk memilih zona Indonesia yang tepat: WIB, WITA, atau WIT.
/// Perangkat di luar ketiga zona itu memakai WIB supaya pengingat tetap jalan.
String zonaWaktuUntukOffset(Duration offset) {
  return switch (offset.inHours) {
    8 => 'Asia/Makassar', // WITA
    9 => 'Asia/Jayapura', // WIT
    _ => 'Asia/Jakarta', // WIB
  };
}

/// Pukul 08:00 pada hari sebelum batas waktu. Lewat dari itu, tidak dijadwalkan.
DateTime? reminderInstant(DateTime deadline, DateTime now) {
  final dueDay = dateOnly(deadline);
  final dayBefore = dueDay.subtract(const Duration(days: 1));
  final scheduled = DateTime(
    dayBefore.year,
    dayBefore.month,
    dayBefore.day,
    reminderHour,
  );
  if (!scheduled.isAfter(now)) {
    return null;
  }
  return scheduled;
}

class TaskReminder {
  TaskReminder._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static Future<void> init() async {
    if (!Platform.isAndroid) {
      return;
    }
    try {
      tzdata.initializeTimeZones();
      final offset = DateTime.now().timeZoneOffset;
      tz.setLocalLocation(tz.getLocation(zonaWaktuUntukOffset(offset)));
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
      _ready = true;
    } catch (error) {
      debugPrint('Pengingat tidak siap: $error');
    }
  }

  static Future<void> rescheduleAll() async {
    if (!_ready) {
      return;
    }
    await _plugin.cancelAll();
    final tasks = await (await AppDatabase.open()).getAllTugas();
    for (final task in tasks) {
      await sync(task);
    }
  }

  static Future<void> sync(Tugas tugas) async {
    final id = tugas.id;
    if (!_ready || id == null) {
      return;
    }
    try {
      await _plugin.cancel(id: id);
      if (tugas.selesai) {
        return;
      }
      final when = reminderInstant(tugas.batasWaktu, DateTime.now());
      if (when == null) {
        return;
      }
      await _plugin.zonedSchedule(
        id: id,
        title: 'Tugas besok',
        body: '${tugas.judul} jatuh tempo besok.',
        scheduledDate: tz.TZDateTime(
          tz.local,
          when.year,
          when.month,
          when.day,
          when.hour,
        ),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'tenggat_tugas',
            'Pengingat tenggat',
            channelDescription:
                'Pengingat satu hari sebelum batas waktu tugas.',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (error) {
      debugPrint('Gagal menjadwalkan pengingat: $error');
    }
  }

  static Future<void> cancel(int id) async {
    if (!_ready) {
      return;
    }
    try {
      await _plugin.cancel(id: id);
    } catch (error) {
      debugPrint('Gagal membatalkan pengingat: $error');
    }
  }
}
