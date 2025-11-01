// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

class AnnouncementModel {
  final int? id;
  final String? audioPath;
  final int? startTime;
  final int? endTime;
  final String? repeatDays;
  AnnouncementModel({
    this.id,
    this.audioPath,
    this.startTime,
    this.endTime,
    this.repeatDays,
  });

  AnnouncementModel copyWith({
    int? id,
    String? audioPath,
    int? startTime,
    int? endTime,
    String? repeatDays,
  }) {
    return AnnouncementModel(
      id: id ?? this.id,
      audioPath: audioPath ?? this.audioPath,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      repeatDays: repeatDays ?? this.repeatDays,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'audioPath': audioPath,
      'startTime': startTime,
      'endTime': endTime,
      'repeatDays': repeatDays,
    };
  }

  factory AnnouncementModel.fromMap(Map<String, dynamic> map) {
    return AnnouncementModel(
      id: map['id'] != null ? map['id'] as int : null,
      audioPath: map['audioPath'] != null ? map['audioPath'] as String : null,
      startTime: map['startTime'] != null ? map['startTime'] as int : null,
      endTime: map['endTime'] != null ? map['endTime'] as int : null,
      repeatDays:
          map['repeatDays'] != null ? map['repeatDays'] as String : null,
    );
  }

  String toJson() => json.encode(toMap());

  factory AnnouncementModel.fromJson(String source) =>
      AnnouncementModel.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  String toString() {
    return 'AnnouncementModel(id: $id, audioPath: $audioPath, startTime: $startTime, endTime: $endTime, repeatDays: $repeatDays)';
  }

  @override
  bool operator ==(covariant AnnouncementModel other) {
    if (identical(this, other)) return true;

    return other.id == id &&
        other.audioPath == audioPath &&
        other.startTime == startTime &&
        other.endTime == endTime &&
        other.repeatDays == repeatDays;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        audioPath.hashCode ^
        startTime.hashCode ^
        endTime.hashCode ^
        repeatDays.hashCode;
  }
}
