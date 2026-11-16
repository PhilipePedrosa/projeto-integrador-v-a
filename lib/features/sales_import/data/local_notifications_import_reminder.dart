import 'package:conecta/core/presentation/formats.dart';
import 'package:conecta/features/sales_import/domain/import_reminder.dart';
import 'package:conecta/features/sales_import/domain/import_week.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class LocalNotificationsImportReminder implements ImportReminder {
  LocalNotificationsImportReminder(this._plugin);

  static const missingWeekId = 1;
  static const nextMondayId = 2;
  static const _title = 'Importação pendente';
  static const _details = NotificationDetails(
    android: AndroidNotificationDetails('import-warning', 'Importação semanal'),
    iOS: DarwinNotificationDetails(),
  );

  final FlutterLocalNotificationsPlugin _plugin;
  Future<void>? _ready;

  @override
  Future<void> show(ImportWeek week) async {
    await _prepare();
    await _plugin.show(
      id: missingWeekId,
      title: _title,
      body: _body(week),
      notificationDetails: _details,
    );
  }

  @override
  Future<void> schedule(ImportWeek week, DateTime at) async {
    await _prepare();
    await _plugin.zonedSchedule(
      id: nextMondayId,
      scheduledDate: tz.TZDateTime.from(
        at,
        tz.getLocation('America/Sao_Paulo'),
      ),
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      title: _title,
      body: _body(week),
    );
  }

  @override
  Future<void> cancelScheduled() => _plugin.cancel(id: nextMondayId);

  Future<void> _prepare() => _ready ??= _initialize();

  Future<void> _initialize() async {
    tz_data.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, sound: true);
    } else {
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
    }
  }

  static String _body(ImportWeek week) {
    return 'Não há vendas importadas da semana de '
        '${formatDayMonth(week.start)} a ${formatDayMonth(week.end)}.';
  }
}
