import 'package:conecta/features/sales_import/data/local_notifications_import_reminder.dart';
import 'package:conecta/features/sales_import/domain/import_week.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:timezone/timezone.dart' as tz;

class MockNotificationsPlugin extends Mock
    implements FlutterLocalNotificationsPlugin {}

class MockAndroidNotifications extends Mock
    implements AndroidFlutterLocalNotificationsPlugin {}

class MockIosNotifications extends Mock
    implements IOSFlutterLocalNotificationsPlugin {}

void main() {
  final week = ImportWeek(
    start: DateTime(2026, 11, 16),
    end: DateTime(2026, 11, 22),
  );

  late MockNotificationsPlugin plugin;
  late MockAndroidNotifications android;
  late MockIosNotifications ios;
  late LocalNotificationsImportReminder reminder;

  setUpAll(() {
    registerFallbackValue(const InitializationSettings());
    registerFallbackValue(const NotificationDetails());
    registerFallbackValue(AndroidScheduleMode.inexactAllowWhileIdle);
    registerFallbackValue(tz.TZDateTime.utc(2026));
  });

  setUp(() {
    plugin = MockNotificationsPlugin();
    android = MockAndroidNotifications();
    ios = MockIosNotifications();
    reminder = LocalNotificationsImportReminder(plugin);

    when(() => plugin.initialize(settings: any(named: 'settings')))
        .thenAnswer((_) async => true);
    when(
      () => plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >(),
    ).thenReturn(android);
    when(
      () => plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >(),
    ).thenReturn(ios);
    when(() => android.requestNotificationsPermission())
        .thenAnswer((_) async => true);
    when(
      () => ios.requestPermissions(
        alert: any(named: 'alert'),
        sound: any(named: 'sound'),
      ),
    ).thenAnswer((_) async => true);
    when(
      () => plugin.show(
        id: any(named: 'id'),
        title: any(named: 'title'),
        body: any(named: 'body'),
        notificationDetails: any(named: 'notificationDetails'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => plugin.zonedSchedule(
        id: any(named: 'id'),
        scheduledDate: any(named: 'scheduledDate'),
        notificationDetails: any(named: 'notificationDetails'),
        androidScheduleMode: any(named: 'androidScheduleMode'),
        title: any(named: 'title'),
        body: any(named: 'body'),
      ),
    ).thenAnswer((_) async {});
    when(() => plugin.cancel(id: any(named: 'id'))).thenAnswer((_) async {});
  });

  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('shows the notification of the missing week (HU27 criterion 1, '
      'RN51)', () async {
    await reminder.show(week);

    final details =
        verify(
              () => plugin.show(
                id: LocalNotificationsImportReminder.missingWeekId,
                title: 'Importação pendente',
                body: 'Não há vendas importadas da semana de 16/11 a 22/11.',
                notificationDetails: captureAny(named: 'notificationDetails'),
              ),
            ).captured.single
            as NotificationDetails;

    expect(details.android!.channelId, 'import-warning');
    expect(details.android!.channelName, 'Importação semanal');
    expect(details.iOS, isNotNull);
  });

  test('asks for the permission of Android before the first notification '
      '(RF34)', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;

    await reminder.show(week);
    await reminder.show(week);

    verify(() => plugin.initialize(settings: any(named: 'settings'))).called(1);
    verify(() => android.requestNotificationsPermission()).called(1);
    verifyNever(
      () => ios.requestPermissions(
        alert: any(named: 'alert'),
        sound: any(named: 'sound'),
      ),
    );
  });

  test('asks for the alert and the sound of iOS before the first '
      'notification (RF34)', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

    await reminder.schedule(week, DateTime.utc(2026, 11, 30, 12));

    verify(() => ios.requestPermissions(alert: true, sound: true)).called(1);
    verifyNever(() => android.requestNotificationsPermission());
  });

  test('schedules the notification for Monday at 9h of Brasília', () async {
    await reminder.schedule(week, DateTime.utc(2026, 11, 30, 12));

    final date =
        verify(
              () => plugin.zonedSchedule(
                id: LocalNotificationsImportReminder.nextMondayId,
                scheduledDate: captureAny(named: 'scheduledDate'),
                notificationDetails: any(named: 'notificationDetails'),
                androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
                title: 'Importação pendente',
                body: 'Não há vendas importadas da semana de 16/11 a 22/11.',
              ),
            ).captured.single
            as tz.TZDateTime;

    expect(date.location.name, 'America/Sao_Paulo');
    expect(date.toUtc(), DateTime.utc(2026, 11, 30, 12));
  });

  test('cancels only the notification of the next Monday', () async {
    await reminder.cancelScheduled();

    verify(
      () => plugin.cancel(id: LocalNotificationsImportReminder.nextMondayId),
    ).called(1);
  });

  test('initializes with the app icon and leaves the permission of iOS to '
      'the explicit request', () async {
    await reminder.show(week);

    final settings =
        verify(() => plugin.initialize(settings: captureAny(named: 'settings')))
                .captured
                .single
            as InitializationSettings;

    expect(settings.android!.defaultIcon, '@mipmap/ic_launcher');
    expect(settings.iOS!.requestAlertPermission, isFalse);
    expect(settings.iOS!.requestBadgePermission, isFalse);
    expect(settings.iOS!.requestSoundPermission, isFalse);
  });

  test('uses different identifiers for the two notifications', () {
    expect(
      LocalNotificationsImportReminder.missingWeekId,
      isNot(LocalNotificationsImportReminder.nextMondayId),
    );
  });
}
