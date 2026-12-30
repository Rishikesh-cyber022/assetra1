import 'package:flutter/foundation.dart';

/// Category of an entry inside the Assetra Activity Tracker.
enum TrackerEntryType {
  contribution('Contribution'),
  task('Completed Task'),
  volunteer('Volunteer Hours');

  const TrackerEntryType(this.label);

  final String label;

  static TrackerEntryType fromString(String? raw) {
    return switch (raw?.toLowerCase()) {
      'completed task' || 'task' => TrackerEntryType.task,
      'volunteer hours' || 'volunteer' => TrackerEntryType.volunteer,
      _ => TrackerEntryType.contribution,
    };
  }
}

/// Logged activity record representing contributions, tasks, or volunteer hours.
@immutable
class TrackerEntry {
  const TrackerEntry({
    required this.id,
    required this.title,
    required this.detail,
    required this.type,
    required this.hoursLogged,
    required this.location,
    required this.timestampMs,
  });

  final String id;
  final String title;
  final String detail;
  final TrackerEntryType type;
  final double hoursLogged;
  final String location;
  final int timestampMs;

  TrackerEntry copyWith({
    String? title,
    String? detail,
    TrackerEntryType? type,
    double? hoursLogged,
    String? location,
    int? timestampMs,
  }) {
    return TrackerEntry(
      id: id,
      title: title ?? this.title,
      detail: detail ?? this.detail,
      type: type ?? this.type,
      hoursLogged: hoursLogged ?? this.hoursLogged,
      location: location ?? this.location,
      timestampMs: timestampMs ?? this.timestampMs,
    );
  }

  factory TrackerEntry.fromFirestore(String id, Map<String, dynamic> data) {
    return TrackerEntry(
      id: id,
      title: (data['title'] as String?)?.trim().isNotEmpty == true
          ? (data['title'] as String).trim()
          : 'Studio Activity',
      detail: (data['detail'] as String?)?.trim() ?? '',
      type: TrackerEntryType.fromString(data['type'] as String?),
      hoursLogged: (data['hoursLogged'] as num?)?.toDouble() ?? 0.0,
      location: (data['location'] as String?)?.trim().isNotEmpty == true
          ? (data['location'] as String).trim()
          : 'Bengaluru Studio',
      timestampMs: (data['timestampMs'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'detail': detail,
        'type': type.label,
        'hoursLogged': hoursLogged,
        'location': location,
        'timestampMs': timestampMs,
      };
}

/// Actionable studio or community task tracked inside the Activity Tracker.
@immutable
class TrackerTask {
  const TrackerTask({
    required this.id,
    required this.title,
    required this.category,
    required this.hoursCredit,
    required this.completed,
    this.completedAtMs,
  });

  final String id;
  final String title;
  final String category;
  final double hoursCredit;
  final bool completed;
  final int? completedAtMs;

  TrackerTask copyWith({
    bool? completed,
    int? completedAtMs,
  }) {
    return TrackerTask(
      id: id,
      title: title,
      category: category,
      hoursCredit: hoursCredit,
      completed: completed ?? this.completed,
      completedAtMs: completedAtMs,
    );
  }

  factory TrackerTask.fromJson(Map<String, dynamic> json) {
    return TrackerTask(
      id: json['id'] as String? ?? 'task',
      title: json['title'] as String? ?? 'Community Task',
      category: json['category'] as String? ?? 'Studio',
      hoursCredit: (json['hoursCredit'] as num?)?.toDouble() ?? 1.0,
      completed: json['completed'] as bool? ?? false,
      completedAtMs: (json['completedAtMs'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'hoursCredit': hoursCredit,
        'completed': completed,
        'completedAtMs': completedAtMs,
      };
}
