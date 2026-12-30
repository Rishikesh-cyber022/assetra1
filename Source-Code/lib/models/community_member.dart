import 'package:flutter/foundation.dart';

/// Volunteer engagement availability for an Assetra community member.
enum VolunteerAvailability {
  active('Active Volunteer'),
  weekends('Weekends Only'),
  onRequest('On Request');

  const VolunteerAvailability(this.label);

  final String label;

  static VolunteerAvailability fromString(String? raw) {
    return switch (raw?.toLowerCase()) {
      'weekends only' || 'weekends' => VolunteerAvailability.weekends,
      'on request' || 'onrequest' || 'on_request' =>
        VolunteerAvailability.onRequest,
      _ => VolunteerAvailability.active,
    };
  }
}

/// Community member profile with volunteer history and contact channels.
@immutable
class CommunityMember {
  const CommunityMember({
    required this.id,
    required this.name,
    required this.role,
    required this.location,
    required this.bio,
    required this.volunteerHours,
    required this.projectsSupported,
    required this.availability,
    required this.skills,
    required this.phone,
    required this.email,
    required this.preferredContact,
    required this.isVerifiedVolunteer,
    required this.joinedYear,
  });

  final String id;
  final String name;
  final String role;
  final String location;
  final String bio;
  final int volunteerHours;
  final int projectsSupported;
  final VolunteerAvailability availability;
  final List<String> skills;
  final String phone;
  final String email;
  final String preferredContact;
  final bool isVerifiedVolunteer;
  final int joinedYear;

  /// Up to two uppercase initials for member monogram badges.
  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'AM';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  CommunityMember copyWith({
    String? name,
    String? role,
    String? location,
    String? bio,
    int? volunteerHours,
    int? projectsSupported,
    VolunteerAvailability? availability,
    List<String>? skills,
    String? phone,
    String? email,
    String? preferredContact,
    bool? isVerifiedVolunteer,
  }) {
    return CommunityMember(
      id: id,
      name: name ?? this.name,
      role: role ?? this.role,
      location: location ?? this.location,
      bio: bio ?? this.bio,
      volunteerHours: volunteerHours ?? this.volunteerHours,
      projectsSupported: projectsSupported ?? this.projectsSupported,
      availability: availability ?? this.availability,
      skills: skills ?? this.skills,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      preferredContact: preferredContact ?? this.preferredContact,
      isVerifiedVolunteer: isVerifiedVolunteer ?? this.isVerifiedVolunteer,
      joinedYear: joinedYear,
    );
  }

  factory CommunityMember.fromFirestore(String id, Map<String, dynamic> data) {
    final rawSkills = data['skills'];
    final parsedSkills = rawSkills is List
        ? rawSkills
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList()
        : const <String>[];

    return CommunityMember(
      id: id,
      name: (data['name'] as String?)?.trim().isNotEmpty == true
          ? (data['name'] as String).trim()
          : 'Assetra Member',
      role: (data['role'] as String?)?.trim().isNotEmpty == true
          ? (data['role'] as String).trim()
          : 'Community Volunteer',
      location: (data['location'] as String?)?.trim().isNotEmpty == true
          ? (data['location'] as String).trim()
          : 'Bengaluru Studio',
      bio: (data['bio'] as String?)?.trim() ?? '',
      volunteerHours: (data['volunteerHours'] as num?)?.toInt() ?? 0,
      projectsSupported: (data['projectsSupported'] as num?)?.toInt() ?? 0,
      availability:
          VolunteerAvailability.fromString(data['availability'] as String?),
      skills: parsedSkills,
      phone: (data['phone'] as String?)?.trim() ?? '',
      email: (data['email'] as String?)?.trim() ?? '',
      preferredContact:
          (data['preferredContact'] as String?)?.trim().isNotEmpty == true
              ? (data['preferredContact'] as String).trim()
              : 'Email',
      isVerifiedVolunteer: data['isVerifiedVolunteer'] as bool? ?? false,
      joinedYear: (data['joinedYear'] as num?)?.toInt() ?? 2026,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'role': role,
        'location': location,
        'bio': bio,
        'volunteerHours': volunteerHours,
        'projectsSupported': projectsSupported,
        'availability': availability.label,
        'skills': skills,
        'phone': phone,
        'email': email,
        'preferredContact': preferredContact,
        'isVerifiedVolunteer': isVerifiedVolunteer,
        'joinedYear': joinedYear,
      };
}
