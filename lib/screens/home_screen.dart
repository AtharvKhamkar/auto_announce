import 'package:auto_announce/models/announcement_model.dart';
import 'package:auto_announce/services/audio_recording_service.dart';
import 'package:auto_announce/services/database_service.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  final AudioRecordingService audioRecordingService =
      AudioRecordingService.instance;
  final DatabaseService databaseService = DatabaseService.instance;

  bool isRecording = false;
  TimeOfDay? startTime;
  TimeOfDay? endTime;
  List<bool> selectedDays = [
    false,
    false,
    false,
    false,
    false,
    false,
    false
  ]; // Mon-Sun
  List<AnnouncementModel> announcements = [];

  late AnimationController _recordingAnimationController;
  late Animation<double> _recordingAnimation;

  final List<String> weekDays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun'
  ];

  @override
  void initState() {
    super.initState();
    _recordingAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _recordingAnimation = Tween<double>(begin: 0.8, end: 1.2).animate(
      CurvedAnimation(
          parent: _recordingAnimationController, curve: Curves.easeInOut),
    );

    _loadAnnouncements();
  }

  @override
  void dispose() {
    _recordingAnimationController.dispose();
    audioRecordingService.dispose();
    super.dispose();
  }

  Future<void> _loadAnnouncements() async {
    final results = await databaseService.queryTable('tbl_announcement');
    setState(() {
      announcements =
          results.map((map) => AnnouncementModel.fromMap(map)).toList();
    });
  }

  Future<void> _toggleRecording() async {
    if (isRecording) {
      await audioRecordingService.stopRecording();
      setState(() => isRecording = false);
      _recordingAnimationController.stop();
    } else {
      await audioRecordingService.startRecording();
      setState(() => isRecording = true);
      _recordingAnimationController.repeat(reverse: true);
    }
  }

  Future<void> _pickStartTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: startTime ?? TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            timePickerTheme: TimePickerThemeData(
              backgroundColor: const Color(0xFF1E1E1E),
              hourMinuteColor: const Color(0xFF3A7BD5).withOpacity(0.2),
              hourMinuteTextColor: Colors.white,
              dayPeriodColor: const Color(0xFF3A7BD5),
              dayPeriodTextColor: Colors.white,
              dialHandColor: const Color(0xFF3A7BD5),
              dialTextColor: Colors.white,
              entryModeIconColor: const Color(0xFF3A7BD5),
            ),
          ),
          child: child!,
        );
      },
    );
    if (time != null) setState(() => startTime = time);
  }

  Future<void> _pickEndTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: endTime ?? TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            timePickerTheme: TimePickerThemeData(
              backgroundColor: const Color(0xFF1E1E1E),
              hourMinuteColor: const Color(0xFF3A7BD5).withOpacity(0.2),
              hourMinuteTextColor: Colors.white,
              dayPeriodColor: const Color(0xFF3A7BD5),
              dayPeriodTextColor: Colors.white,
              dialHandColor: const Color(0xFF3A7BD5),
              dialTextColor: Colors.white,
              entryModeIconColor: const Color(0xFF3A7BD5),
            ),
          ),
          child: child!,
        );
      },
    );
    if (time != null) setState(() => endTime = time);
  }

  void _toggleDay(int index) {
    setState(() {
      selectedDays[index] = !selectedDays[index];
    });
  }

  String _getSelectedDaysString() {
    List<String> selected = [];
    for (int i = 0; i < weekDays.length; i++) {
      if (selectedDays[i]) selected.add(weekDays[i]);
    }
    return selected.isEmpty
        ? 'Mon,Tue,Wed,Thu,Fri,Sat,Sun'
        : selected.join(',');
  }

  Future<void> _saveAnnouncement() async {
    final filePath = audioRecordingService.currentFilePath;
    if (filePath == null || filePath.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please record audio first'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (startTime == null || endTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select start and end times'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final now = DateTime.now();
    final startDateTime = DateTime(
        now.year, now.month, now.day, startTime!.hour, startTime!.minute);
    final endDateTime =
        DateTime(now.year, now.month, now.day, endTime!.hour, endTime!.minute);

    final announcement = AnnouncementModel(
      audioPath: filePath,
      startTime: startDateTime.millisecondsSinceEpoch,
      endTime: endDateTime.millisecondsSinceEpoch,
      repeatDays: _getSelectedDaysString(),
    );

    await databaseService.insert('tbl_announcement', announcement.toMap());
    await _loadAnnouncements();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Announcement saved successfully!'),
        backgroundColor: Colors.green,
      ),
    );

    // Reset form
    setState(() {
      startTime = null;
      endTime = null;
      selectedDays = [false, false, false, false, false, false, false];
    });
  }

  String _formatTime(int milliseconds) {
    final dateTime = DateTime.fromMillisecondsSinceEpoch(milliseconds);
    return DateFormat.jm().format(dateTime);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Auto Announce'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadAnnouncements,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                audioRecordingSection(),
                const SizedBox(height: 16),

                timeSelectionSection(),

                const SizedBox(height: 16),

                daySelectionSection(),

                const SizedBox(height: 16),

                // Save Button
                ElevatedButton.icon(
                  onPressed: _saveAnnouncement,
                  icon: const Icon(Icons.save),
                  label: const Text('Save Announcement'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                  ),
                ),

                const SizedBox(height: 32),

                // Announcements List
                Text(
                  'Saved Announcements (${announcements.length})',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
              ]),
            ),
          ),
          activeAnnouncementListSection()
        ],
      ),
    );
  }

  /// Recording Section
  Widget audioRecordingSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(
              Icons.mic,
              size: 48,
              color: isRecording ? Colors.red : Colors.white70,
            ),
            const SizedBox(height: 16),
            AnimatedBuilder(
              animation: _recordingAnimation,
              builder: (context, child) {
                return Transform.scale(
                  scale: isRecording ? _recordingAnimation.value : 1.0,
                  child: ElevatedButton.icon(
                    onPressed: _toggleRecording,
                    icon: Icon(isRecording ? Icons.stop : Icons.mic),
                    label: Text(
                        isRecording ? 'Stop Recording' : 'Start Recording'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isRecording ? Colors.red : null,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 32, vertical: 16),
                    ),
                  ),
                );
              },
            ),
            if (audioRecordingService.currentFilePath != null) ...[
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: audioRecordingService.playRecording,
                    icon: const Icon(Icons.play_arrow, color: Colors.green),
                    tooltip: 'Play Recording',
                  ),
                  const SizedBox(width: 16),
                  const Text(
                    'Recording Available',
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Time Selection Section
  Widget timeSelectionSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Schedule Times',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Start Time',
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _pickStartTime,
                          child: Text(
                            startTime != null
                                ? startTime!.format(context)
                                : 'Pick Start Time',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'End Time',
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _pickEndTime,
                          child: Text(
                            endTime != null
                                ? endTime!.format(context)
                                : 'Pick End Time',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Days Selection Section
  Widget daySelectionSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Repeat Days',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(
                weekDays.length,
                (index) => FilterChip(
                  label: Text(weekDays[index]),
                  selected: selectedDays[index],
                  onSelected: (_) => _toggleDay(index),
                  selectedColor: const Color(0xFF3A7BD5).withOpacity(0.2),
                  checkmarkColor: const Color(0xFF3A7BD5),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              selectedDays.where((selected) => selected).isEmpty
                  ? 'Daily'
                  : 'Selected: ${weekDays.where((day) => selectedDays[weekDays.indexOf(day)]).join(', ')}',
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Active announcements List
  SliverPadding activeAnnouncementListSection() {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final announcement = announcements[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFF3A7BD5).withOpacity(0.2),
                  child: const Icon(Icons.volume_up, color: Color(0xFF3A7BD5)),
                ),
                title: Text(
                  '${_formatTime(announcement.startTime!)} - ${_formatTime(announcement.endTime!)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                subtitle: Text(
                  '${announcement.repeatDays ?? 'Daily'}',
                  style: const TextStyle(color: Colors.white70),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () async {
                    await databaseService.deleteFromTable(
                      'tbl_announcement',
                      where: 'id = ?',
                      whereArgs: [announcement.id],
                    );
                    await _loadAnnouncements();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Announcement deleted')),
                    );
                  },
                  tooltip: 'Delete',
                ),
                onTap: () {
                  Navigator.pushNamed(
                    context,
                    '/announcementPlayer',
                    arguments: {'announcementId': announcement.id.toString()},
                  );
                },
              ),
            );
          },
          childCount: announcements.length,
        ),
      ),
    );
  }
}
