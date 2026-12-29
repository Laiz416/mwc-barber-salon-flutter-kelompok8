// UC10: pengingat lokal Android; tidak mengubah status reservasi.
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../models/demo_data.dart';

class ReminderService {
  ReminderService._();
  static final instance = ReminderService._();
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void> _queue = Future.value();
  bool _ready = false;
  late tz.Location _jakarta;
  String? pendingPayload;
  VoidCallback? onTap;
  String status = 'Belum disinkronkan.';
  bool permissionGranted = false;
  bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> initialize() async {
    if (!supported || _ready) return;
    tzdata.initializeTimeZones();
    _jakarta = tz.getLocation('Asia/Jakarta');
    await _plugin.initialize(
      const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
      onDidReceiveNotificationResponse: (response) {
        pendingPayload = response.payload;
        onTap?.call();
      },
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      pendingPayload = launch?.notificationResponse?.payload;
    }
    _ready = true;
  }

  Future<void> _enqueue(Future<void> Function() action) {
    _queue = _queue.then((_) async {
      try { await action(); }
      catch (_) { status = 'Pengingat gagal disinkronkan. Coba refresh atau cek izin Android.'; }
    });
    return _queue;
  }

  Future<void> sync(DemoAccount account, List<DemoReservation> rows) {
    // Ambil salinan nilai sebelum operasi async; start adalah jam dinding WIB.
    final times = <int, DateTime>{};
    if (account.role == AccountRole.customer) {
      for (final r in rows.where((r) => owns(account,r) && r.status == 'Dikonfirmasi')) {
        times[r.id] = r.start;
      }
    }
    return _enqueue(() async {
      final prefs = await SharedPreferences.getInstance();
      final enabled = prefs.getBool('mwc_reminder_${account.uid}') ?? true;
      if (account.role == AccountRole.customer) reminderEnabled[account.username] = enabled;
      if (!supported) {
        status = 'Pratinjau saja. Notifikasi lokal tersedia di Android.';
        return;
      }
      await initialize();
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()!;
      if (!enabled || account.role != AccountRole.customer) {
        await _plugin.cancelAll();
        status = 'Pengingat dinonaktifkan.';
        return;
      }
      if (!(await android.areNotificationsEnabled() ?? false)) {
        permissionGranted = false;
        await _plugin.cancelAll();
        status = 'Izin notifikasi belum diberikan. Ketuk Aktifkan izin.';
        return;
      }
      permissionGranted = true;
      final exact = await android.canScheduleExactNotifications() ?? false;
      final desired = <int, String>{};
      final schedule = <int, tz.TZDateTime>{};
      for (final entry in times.entries) {
        for (final h in [2,1]) {
          final wall = entry.value.subtract(Duration(hours:h));
          final date = tz.TZDateTime(_jakarta,wall.year,wall.month,wall.day,wall.hour,wall.minute);
          if (!date.isAfter(tz.TZDateTime.now(_jakarta))) continue;
          final id = entry.key * 2 + (h == 2 ? 0 : 1);
          desired[id] = '${account.uid}|${entry.key}|$h|${date.millisecondsSinceEpoch}|$exact';
          schedule[id] = date;
        }
      }
      final existing = await _plugin.pendingNotificationRequests();
      for (final request in existing) {
        if (desired[request.id] != request.payload) await _plugin.cancel(request.id);
        else { desired.remove(request.id); schedule.remove(request.id); }
      }
      for (final entry in desired.entries) {
        final date = schedule[entry.key]!;
        if (!date.isAfter(tz.TZDateTime.now(_jakarta))) continue;
        final fields = entry.value.split('|');
        await _plugin.zonedSchedule(
          entry.key, 'Pengingat MWC BARBER',
          'Reservasi RSV-${fields[1]} dalam ${fields[2]} jam. Ketuk untuk melihat detail.',
          date,
          const NotificationDetails(android: AndroidNotificationDetails(
            'mwc_reminder', 'Pengingat reservasi',
            channelDescription: 'Pengingat H-2 dan H-1 jam sebelum jadwal reservasi.',
            importance: Importance.high, priority: Priority.high)),
          androidScheduleMode: exact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle,
          payload:entry.value,
        );
      }
      status = exact ? 'Pengingat Android aktif.' : 'Pengingat aktif, waktu dapat bergeser karena izin alarm tepat waktu belum tersedia.';
    });
  }

  Future<void> setEnabled(DemoAccount account, bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('mwc_reminder_${account.uid}',enabled);
      reminderEnabled[account.username] = enabled;
      if (enabled) await requestPermissions();
      await sync(account,reservations);
    } catch (_) { status = 'Pengaturan pengingat gagal disimpan.'; }
  }

  Future<void> requestPermissions() => _enqueue(() async {
    if (!supported) { status = 'Izin notifikasi hanya tersedia di Android.'; return; }
    await initialize();
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()!;
    final allowed = await android.requestNotificationsPermission();
    permissionGranted = allowed == true || (await android.areNotificationsEnabled() ?? false);
    if (allowed == true && !(await android.canScheduleExactNotifications() ?? false)) {
      await android.requestExactAlarmsPermission();
    }
  });

  Future<void> clear() => _enqueue(() async {
    if (supported) { await initialize(); await _plugin.cancelAll(); }
    pendingPayload = null;
    permissionGranted = false;
    status = 'Belum disinkronkan.';
  });
}
