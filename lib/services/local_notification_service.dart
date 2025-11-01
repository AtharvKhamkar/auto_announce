import 'dart:io';

import 'package:auto_announce/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class LocalNotificationService {
  LocalNotificationService._();
  static final LocalNotificationService _instance =
      LocalNotificationService._();
  static LocalNotificationService get instance => _instance;

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  ///Initialize notification service
  Future<void> initializeNotification() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);

    ///initialize
    await _notificationsPlugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        debugPrint("Notification clicked: ${response.payload}");

        if (response.payload != null && response.payload!.isNotEmpty) {
          final announcementId = response.payload;
          navigatorKey.currentState?.pushNamed('/announcementPlayer',
              arguments: {'announcementId': announcementId});
        }
      },
    );

    await handleTerminatedStateNotificationTap();

    await requestNotificationPermissions();
  }

  //Handling notification tap when app is in the terminated state
  Future<void> handleTerminatedStateNotificationTap() async {
    final NotificationAppLaunchDetails? appLaunchDetails =
        await _notificationsPlugin.getNotificationAppLaunchDetails();

    if (appLaunchDetails != null &&
        appLaunchDetails.didNotificationLaunchApp &&
        appLaunchDetails.notificationResponse?.payload != null) {
      final announcementId = appLaunchDetails.notificationResponse?.payload;
      Future.delayed(const Duration(milliseconds: 500), () {
        navigatorKey.currentState?.pushNamed('/announcementPlayer',
            arguments: {'announcementId': announcementId});
      });
    }
  }

  ///Request handler for accessing notification permissions
  Future<void> requestNotificationPermissions() async {
    try {
      if (Platform.isAndroid) {
        final androidPlugin =
            _notificationsPlugin.resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();

        final bool? isGranted =
            await androidPlugin?.requestNotificationsPermission();
        debugPrint(
            'Status of the android notification permission :: $isGranted');
      } else if (Platform.isIOS) {
        final iosPlugin =
            _notificationsPlugin.resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin>();

        final bool? isGranted = await iosPlugin?.requestPermissions(
          badge: true,
          alert: true,
          sound: true,
        );
        debugPrint('Status of the ios notification permission :: $isGranted');
      }
    } catch (e) {
      debugPrint(
          'ERROR :: LocalNotificationService.requestNotificationPermissions :: ${e.toString()}');
    }
  }

  Future<void> showNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'auto_announce_channel',
      'Auto Announce',
      channelDescription: 'Notifies when announcement starts',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
    );

    const details = NotificationDetails(android: androidDetails);

    await _notificationsPlugin.show(0, title, body, details, payload: payload);
  }
}
