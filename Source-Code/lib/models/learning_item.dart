import 'package:flutter/foundation.dart';

/// Distinguishes between reading guides and step-by-step tutorials.
enum LessonType {
  resource('Resource'),
  tutorial('Tutorial');

  const LessonType(this.label);

  final String label;
}

/// Logical icon identifier for achievement badges.
enum BadgeKind {
  scholar,
  brush,
  science,
  eco,
  trophy,
}

/// Educational article or interactive tutorial inside the Learning Center.
@immutable
class LearningItem {
  const LearningItem({
    required this.id,
    required this.title,
    required this.category,
    required this.type,
    required this.durationMinutes,
    required this.difficulty,
    required this.summary,
    required this.keyTakeaways,
    required this.steps,
  });

  final String id;
  final String title;
  final String category;
  final LessonType type;
  final int durationMinutes;
  final String difficulty;
  final String summary;
  final List<String> keyTakeaways;
  final List<String> steps;
}

/// Achievement badge unlocked through Learning Center progress.
@immutable
class AchievementBadge {
  const AchievementBadge({
    required this.id,
    required this.title,
    required this.description,
    required this.kind,
    required this.requirementText,
  });

  final String id;
  final String title;
  final String description;
  final BadgeKind kind;
  final String requirementText;
}
