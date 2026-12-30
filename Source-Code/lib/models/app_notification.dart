import 'package:flutter/foundation.dart';

/// Categories of notifications surfaced in the Assetra inbox.
enum NotificationCategory {
  assetUpdate('Assets Update'),
  communityRequest('Community Request'),
  importantAlert('Important Alert');

  const NotificationCategory(this.label);

  final String label;

  static NotificationCategory fromString(String? raw) {
    return switch (raw?.toLowerCase()) {
      'community request' || 'community' || 'request' =>
        NotificationCategory.communityRequest,
      'important alert' || 'alert' => NotificationCategory.importantAlert,
      _ => NotificationCategory.assetUpdate,
    };
  }
}

/// Notification record supporting asset updates, community requests, and alerts.
@immutable
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.category,
    required this.location,
    required this.isRead,
    required this.timestampMs,
    this.isUrgent = false,
  });

  final String id;
  final String title;
  final String message;
  final NotificationCategory category;
  final String location;
  final bool isRead;
  final int timestampMs;
  final bool isUrgent;

  AppNotification copyWith({
    bool? isRead,
    String? title,
    String? message,
  }) {
    return AppNotification(
      id: id,
      title: title ?? this.title,
      message: message ?? this.message,
      category: category,
      location: location,
      isRead: isRead ?? this.isRead,
      timestampMs: timestampMs,
      isUrgent: isUrgent,
    );
  }

  factory AppNotification.fromFirestore(
    String id,
    Map<String, dynamic> data,
  ) {
    return AppNotification(
      id: id,
      title: (data['title'] as String?)?.trim().isNotEmpty == true
          ? (data['title'] as String).trim()
          : 'Studio Update',
      message: (data['message'] as String?)?.trim() ?? '',
      category: NotificationCategory.fromString(data['category'] as String?),
      location: (data['location'] as String?)?.trim().isNotEmpty == true
          ? (data['location'] as String).trim()
          : 'Assetra Studio',
      isRead: data['isRead'] as bool? ?? false,
      timestampMs: (data['timestampMs'] as num?)?.toInt() ?? 0,
      isUrgent: data['isUrgent'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'message': message,
        'category': category.label,
        'location': location,
        'isRead': isRead,
        'timestampMs': timestampMs,
        'isUrgent': isUrgent,
      };
}
