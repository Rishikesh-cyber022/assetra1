import 'package:flutter/foundation.dart';

/// Lifecycle state for a community asset or material request.
enum NeedStatus {
  open('Open', 0),
  inReview('In Review', 1),
  fulfilled('Fulfilled', 2);

  const NeedStatus(this.label, this.stepIndex);

  final String label;
  final int stepIndex;

  static NeedStatus fromString(String? raw) {
    return switch (raw?.toLowerCase()) {
      'in review' || 'inreview' || 'in_review' => NeedStatus.inReview,
      'fulfilled' => NeedStatus.fulfilled,
      _ => NeedStatus.open,
    };
  }
}

/// Priority level assigned when reporting a community need.
enum NeedUrgency {
  low('Low'),
  medium('Medium'),
  high('High');

  const NeedUrgency(this.label);

  final String label;

  static NeedUrgency fromString(String? raw) {
    return switch (raw?.toLowerCase()) {
      'high' => NeedUrgency.high,
      'low' => NeedUrgency.low,
      _ => NeedUrgency.medium,
    };
  }
}

/// Community need / material request tracked through Assetra.
@immutable
class CommunityNeed {
  const CommunityNeed({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.location,
    required this.urgency,
    required this.status,
    required this.requesterName,
    required this.requesterEmail,
    required this.createdAtMs,
  });

  final String id;
  final String title;
  final String category;
  final String description;
  final String location;
  final NeedUrgency urgency;
  final NeedStatus status;
  final String requesterName;
  final String requesterEmail;
  final int createdAtMs;

  CommunityNeed copyWith({
    String? title,
    String? category,
    String? description,
    String? location,
    NeedUrgency? urgency,
    NeedStatus? status,
  }) {
    return CommunityNeed(
      id: id,
      title: title ?? this.title,
      category: category ?? this.category,
      description: description ?? this.description,
      location: location ?? this.location,
      urgency: urgency ?? this.urgency,
      status: status ?? this.status,
      requesterName: requesterName,
      requesterEmail: requesterEmail,
      createdAtMs: createdAtMs,
    );
  }

  factory CommunityNeed.fromFirestore(String id, Map<String, dynamic> data) {
    return CommunityNeed(
      id: id,
      title: (data['title'] as String?)?.trim().isNotEmpty == true
          ? (data['title'] as String).trim()
          : 'Community Request',
      category: (data['category'] as String?)?.trim().isNotEmpty == true
          ? (data['category'] as String).trim()
          : 'Wall Paint',
      description: (data['description'] as String?)?.trim() ?? '',
      location: (data['location'] as String?)?.trim().isNotEmpty == true
          ? (data['location'] as String).trim()
          : 'Bengaluru Studio',
      urgency: NeedUrgency.fromString(data['urgency'] as String?),
      status: NeedStatus.fromString(data['status'] as String?),
      requesterName: (data['requesterName'] as String?)?.trim().isNotEmpty == true
          ? (data['requesterName'] as String).trim()
          : 'Community Member',
      requesterEmail: (data['requesterEmail'] as String?)?.trim() ?? '',
      createdAtMs: data['createdAtMs'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'description': description,
        'location': location,
        'urgency': urgency.label,
        'status': status.label,
        'requesterName': requesterName,
        'requesterEmail': requesterEmail,
        'createdAtMs': createdAtMs,
      };
}
