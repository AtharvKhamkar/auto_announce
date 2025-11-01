import 'dart:async';
import 'package:auto_announce/services/local_notification_service.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:just_audio/just_audio.dart';
import 'database_service.dart';
import '../models/announcement_model.dart';

Future<void> initializeService() async {
  final service = FlutterBackgroundService();

  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onStart,
      isForegroundMode: true,
      autoStart: true,
      notificationChannelId: 'market_voice_channel',
      initialNotificationTitle: 'MarketVoice Running',
      initialNotificationContent: 'Announcement scheduler active',
    ),
    iosConfiguration: IosConfiguration(),
  );

  await service.startService();
}

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  final player = AudioPlayer();
  final dbService = DatabaseService.instance;
  bool isPlaying = false;
  AnnouncementModel? currentAnnouncement;

  if (service is AndroidServiceInstance) {
    // ✅ Immediately set a foreground notification
    await service.setForegroundNotificationInfo(
      title: 'Auto Announce',
      content: 'Recording service running...',
    );

    service.on('stopService').listen((event) {
      service.stopSelf();
    });
  }

  Timer.periodic(const Duration(seconds: 30), (timer) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final announcements = await dbService.queryTable('tbl_announcement');

    for (var ann in announcements) {
      final model = AnnouncementModel.fromMap(ann);

      final start = model.startTime ?? 0;
      final end = model.endTime ?? 0;

      if (now >= start && now <= end) {
        if (!isPlaying || currentAnnouncement?.id != model.id) {
          isPlaying = true;
          currentAnnouncement = model;
          final audioPath = model.audioPath ?? '';

          if (audioPath.isNotEmpty) {
            await LocalNotificationService.instance.showNotification(
              title: 'Announcement Started',
              body: 'Playing continuous announcement now.',
              payload: '${model.id}',
            );

            await player.setFilePath(audioPath);
            player.setLoopMode(LoopMode.one);
            await player.play();
          }
        }
      } else {
        if (isPlaying && currentAnnouncement?.id == model.id) {
          await player.stop();
          isPlaying = false;
          currentAnnouncement = null;

          await LocalNotificationService.instance.showNotification(
            title: 'Announcement Stopped',
            body: 'Scheduled announcement has ended.',
          );
        }
      }
    }
  });
}
