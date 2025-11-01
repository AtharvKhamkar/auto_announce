import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:just_audio/just_audio.dart';

class AudioRecordingService {
  AudioRecordingService._();

  static final AudioRecordingService _instance = AudioRecordingService._();

  /// Singleton instance
  static AudioRecordingService get instance => _instance;

  final AudioRecorder record = AudioRecorder();
  final AudioPlayer player = AudioPlayer();

  String filePath = '';

  String? get currentFilePath => filePath;

  Future<bool> isRecording() => record.isRecording();
  Future<bool> isPaused() => record.isPaused();

  Future<void> startRecording() async {
    final hasPermission = await record.hasPermission();

    if (!hasPermission) {
      throw Exception('Microphone permissions have not been granted');
    }

    Directory? dir;

    if (Platform.isAndroid) {
      dir = Directory('/storage/emulated/0/Download');
      if (!await dir.exists()) {
        dir = await getExternalStorageDirectory();
      }
    } else if (Platform.isIOS) {
      dir = await getApplicationDocumentsDirectory();
    }

    final savedFilePath =
        '${dir!.path}/announcement_${DateTime.now().millisecondsSinceEpoch}.wav';

    filePath = savedFilePath;

    await record.start(
      RecordConfig(
        encoder: AudioEncoder.wav,
        bitRate: 128000,
        sampleRate: 44100,
      ),
      path: filePath,
    );

    debugPrint('Recording started → $filePath');
  }

  Future<void> pauseRecording() async {
    if (await record.isRecording()) {
      await record.pause();
      debugPrint('Recording paused');
    }
  }

  Future<void> resumeRecording() async {
    if (await record.isPaused()) {
      await record.resume();
      debugPrint('Recording resumed');
    }
  }

  Future<File?> stopRecording() async {
    final path = await record.stop();
    if (path == null) return null;
    debugPrint('Recording saved → $path');
    return File(path);
  }

  Future<void> playRecording() async {
    if (filePath.isEmpty) {
      debugPrint('No recording available to play');
      return;
    }

    try {
      await player.setFilePath(filePath);
      await player.play();
    } catch (e) {
      debugPrint('ERROR :: AudioRecordingService.playRecording :: $e');
    }
  }

  Future<void> dispose() async {
    filePath = '';
    await record.dispose();
    await player.dispose();
  }
}
