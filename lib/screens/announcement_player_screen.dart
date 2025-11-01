import 'package:auto_announce/services/database_service.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:intl/intl.dart';

class AnnouncementPlayerScreen extends StatefulWidget {
  const AnnouncementPlayerScreen({super.key});

  @override
  State<AnnouncementPlayerScreen> createState() =>
      _AnnouncementPlayerScreenState();
}

class _AnnouncementPlayerScreenState extends State<AnnouncementPlayerScreen>
    with TickerProviderStateMixin {
  final AudioPlayer _player = AudioPlayer();
  final DatabaseService instance = DatabaseService.instance;
  bool _isPlaying = false;
  String? announcementId;
  String audioFilePath = '';
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;

  late AnimationController _waveAnimationController;
  late Animation<double> _waveAnimation;

  @override
  void initState() {
    super.initState();
    _waveAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    )..repeat(reverse: true);

    _waveAnimation = Tween<double>(begin: 0.8, end: 1.2).animate(
      CurvedAnimation(
          parent: _waveAnimationController, curve: Curves.easeInOut),
    );

    _player.positionStream.listen((position) {
      setState(() => _position = position);
    });

    _player.durationStream.listen((duration) {
      setState(() => _duration = duration ?? Duration.zero);
    });

    _player.playerStateStream.listen((state) {
      setState(() {
        _isPlaying = state.playing;
      });
    });
  }

  @override
  void dispose() {
    _waveAnimationController.dispose();
    _player.dispose();
    super.dispose();
  }

  @override
  Future<void> didChangeDependencies() async {
    super.didChangeDependencies();
    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    announcementId = args?['announcementId'];

    if (announcementId != null) {
      debugPrint("🎧 Received Announcement ID: $announcementId");
      audioFilePath = await getFilePathByAnnouncementId(announcementId!);
      if (audioFilePath.isNotEmpty) {
        await _player.setFilePath(audioFilePath);
      }
    }
  }

  Future<String> getFilePathByAnnouncementId(String id) async {
    String path = '';
    final List<Map<String, dynamic>> results = await instance.queryTable(
      'tbl_announcement',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (results.isNotEmpty) {
      final announcement = results.first;
      path = announcement['audioPath'] as String;
    }
    return path;
  }

  Future<void> _togglePlayPause() async {
    if (_isPlaying) {
      await _player.pause();
    } else {
      if (_player.duration == null) {
        await _player.setFilePath(audioFilePath);
      }
      await _player.play();
    }
  }

  void _seekTo(Duration position) {
    _player.seek(position);
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Announcement Player'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(),
            tooltip: 'Close',
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.center,
            radius: 1.2,
            colors: [
              const Color(0xFF1E1E1E).withOpacity(0.8),
              const Color(0xFF121212),
            ],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Animated Waveform Visual
              AnimatedBuilder(
                animation: _waveAnimation,
                builder: (context, child) {
                  return Transform.scale(
                    scale: _isPlaying ? _waveAnimation.value : 1.0,
                    child: Container(
                      width: 200,
                      height: 200,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            _isPlaying
                                ? Colors.blue.withOpacity(0.3)
                                : Colors.grey.withOpacity(0.2),
                            Colors.transparent,
                          ],
                        ),
                      ),
                      child: Icon(
                        _isPlaying ? Icons.volume_up : Icons.volume_off,
                        size: 80,
                        color: _isPlaying ? Colors.blue : Colors.white70,
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 40),

              // Audio Controls
              Card(
                margin: const EdgeInsets.symmetric(horizontal: 32),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      // Progress Bar
                      if (_duration != Duration.zero) ...[
                        Slider(
                          value: _position.inSeconds.toDouble(),
                          min: 0,
                          max: _duration.inSeconds.toDouble(),
                          onChanged: (value) {
                            _seekTo(Duration(seconds: value.toInt()));
                          },
                          activeColor: const Color(0xFF3A7BD5),
                          inactiveColor: Colors.white24,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _formatDuration(_position),
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              _formatDuration(_duration),
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],

                      const SizedBox(height: 24),

                      // Play/Pause Button
                      ElevatedButton.icon(
                        onPressed: _togglePlayPause,
                        icon: Icon(
                          _isPlaying ? Icons.pause : Icons.play_arrow,
                          size: 28,
                        ),
                        label: Text(
                          _isPlaying ? 'Pause' : 'Play Announcement',
                          style: const TextStyle(fontSize: 16),
                        ),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32,
                            vertical: 16,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Action Buttons
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            onPressed: () {
                              _seekTo(Duration.zero);
                            },
                            icon: const Icon(Icons.replay),
                            tooltip: 'Restart',
                            color: Colors.white70,
                          ),
                          const SizedBox(width: 24),
                          IconButton(
                            onPressed: () {
                              _seekTo(_position - const Duration(seconds: 10));
                            },
                            icon: const Icon(Icons.replay_10),
                            tooltip: 'Rewind 10s',
                            color: Colors.white70,
                          ),
                          const SizedBox(width: 24),
                          IconButton(
                            onPressed: () {
                              _seekTo(_position + const Duration(seconds: 10));
                            },
                            icon: const Icon(Icons.forward_10),
                            tooltip: 'Forward 10s',
                            color: Colors.white70,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // Status Text
              Text(
                _isPlaying ? 'Playing Announcement' : 'Announcement Paused',
                style: TextStyle(
                  color: _isPlaying ? Colors.green : Colors.white54,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
