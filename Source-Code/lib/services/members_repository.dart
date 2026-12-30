import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/community_member.dart';

/// Abstract backend for Community Members supporting Cloud Firestore and tests.
abstract class MembersBackend {
  bool get isFirestoreConnected;

  Stream<List<CommunityMember>> watchMembers();
  Future<void> saveMember(CommunityMember member);
}

/// Live Cloud Firestore backend for the `community_members` collection.
class FirestoreMembersBackend implements MembersBackend {
  FirestoreMembersBackend({this.collectionPath = 'community_members'});

  final String collectionPath;

  @override
  bool get isFirestoreConnected => Firebase.apps.isNotEmpty;

  @override
  Stream<List<CommunityMember>> watchMembers() {
    if (!isFirestoreConnected) {
      return Stream<List<CommunityMember>>.value(const []);
    }
    try {
      return FirebaseFirestore.instance
          .collection(collectionPath)
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map((doc) => CommunityMember.fromFirestore(doc.id, doc.data()))
                .toList(),
          )
          .handleError((_, _) => <CommunityMember>[]);
    } catch (_) {
      return Stream<List<CommunityMember>>.value(const []);
    }
  }

  @override
  Future<void> saveMember(CommunityMember member) async {
    if (!isFirestoreConnected) return;
    await FirebaseFirestore.instance
        .collection(collectionPath)
        .doc(member.id)
        .set(member.toJson(), SetOptions(merge: true));
  }
}

/// Coordinates community member profiles, volunteer rosters, and contact data.
class MembersRepository extends ChangeNotifier {
  MembersRepository({MembersBackend? backend})
      : _backend = backend ?? FirestoreMembersBackend();

  static const _storageKey = 'paint_picker.community_members';

  final MembersBackend _backend;
  final List<CommunityMember> _localMembers = [];
  bool _loaded = false;

  static const List<CommunityMember> _seedMembers = [
    CommunityMember(
      id: 'member-ananya',
      name: 'Ananya Rao',
      role: 'Colour & Material Lead',
      location: 'Indiranagar · Bengaluru',
      bio:
          'Architect coordinating surplus mineral paint donations and daylight swatch workshops for neighbourhood libraries.',
      volunteerHours: 84,
      projectsSupported: 14,
      availability: VolunteerAvailability.active,
      skills: ['Daylight Matching', 'Limewash Prep', 'Low-VOC Mix'],
      phone: '+91 98450 21490',
      email: 'ananya@assetra.app',
      preferredContact: 'Phone / WhatsApp',
      isVerifiedVolunteer: true,
      joinedYear: 2024,
    ),
    CommunityMember(
      id: 'member-vikram',
      name: 'Vikram Menon',
      role: 'Lighting & Finish Advisor',
      location: 'Koregaon Park · Pune',
      bio:
          'Helps community clinics and co-working halls pair warm tungsten lighting with calm sage and alabaster tones.',
      volunteerHours: 56,
      projectsSupported: 9,
      availability: VolunteerAvailability.weekends,
      skills: ['Tungsten Pairing', 'Trim Finishes', 'Primer Audit'],
      phone: '+91 98220 44180',
      email: 'vikram@assetra.app',
      preferredContact: 'Email',
      isVerifiedVolunteer: true,
      joinedYear: 2025,
    ),
    CommunityMember(
      id: 'member-meera',
      name: 'Meera Nair',
      role: 'Mural & Restoration Mentor',
      location: 'Boat Club · Chennai',
      bio:
          'Leads weekend coastal-climate facade teams focused on breathable terracotta and durable eggshell coatings.',
      volunteerHours: 48,
      projectsSupported: 8,
      availability: VolunteerAvailability.weekends,
      skills: ['Surface Prep', 'Mural Grid', 'Coastal Coat'],
      phone: '+91 98401 77320',
      email: 'meera@assetra.app',
      preferredContact: 'Phone / WhatsApp',
      isVerifiedVolunteer: true,
      joinedYear: 2025,
    ),
    CommunityMember(
      id: 'member-kiran',
      name: 'Kiran Varma',
      role: 'Logistics & Tool Steward',
      location: 'Fort Kochi · Kochi',
      bio:
          'Maintains shared rollers, drop cloths, and eco paint banks for verified local volunteer drives.',
      volunteerHours: 32,
      projectsSupported: 6,
      availability: VolunteerAvailability.onRequest,
      skills: ['Tool Lending', 'Inventory Drop', 'Brush Care'],
      phone: '+91 94471 88210',
      email: 'kiran@assetra.app',
      preferredContact: 'Studio Pickup',
      isVerifiedVolunteer: false,
      joinedYear: 2026,
    ),
  ];

  bool get isFirestoreConnected => _backend.isFirestoreConnected;

  List<CommunityMember> get currentMembers {
    if (!_loaded && _localMembers.isEmpty) {
      return List<CommunityMember>.unmodifiable(_seedMembers);
    }
    return List<CommunityMember>.unmodifiable(_localMembers);
  }

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getStringList(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        _localMembers
          ..clear()
          ..addAll(raw
              .map((entry) {
                try {
                  final map = Map<String, dynamic>.from(
                    jsonDecode(entry) as Map,
                  );
                  return CommunityMember.fromFirestore(
                    map['id'] as String,
                    map,
                  );
                } catch (_) {
                  return null;
                }
              })
              .whereType<CommunityMember>());
      } else {
        _localMembers
          ..clear()
          ..addAll(_seedMembers);
      }
    } catch (_) {
      _localMembers
        ..clear()
        ..addAll(_seedMembers);
    }
    notifyListeners();
  }

  Stream<List<CommunityMember>> watchMembers() {
    if (!isFirestoreConnected) {
      return Stream<List<CommunityMember>>.value(currentMembers);
    }
    return _backend.watchMembers().map((remote) {
      if (remote.isEmpty) return currentMembers;
      final sorted = [...remote]
        ..sort((a, b) => b.volunteerHours.compareTo(a.volunteerHours));
      return sorted;
    });
  }

  Future<CommunityMember> registerVolunteer(CommunityMember member) async {
    if (!_loaded) await load();
    _localMembers.removeWhere((existing) => existing.id == member.id);
    _localMembers.insert(0, member);
    await _persistLocal();
    if (isFirestoreConnected) {
      await _backend.saveMember(member);
    }
    notifyListeners();
    return member;
  }

  Future<void> _persistLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        _storageKey,
        _localMembers.map((m) => jsonEncode(m.toJson())).toList(),
      );
    } catch (_) {
      // Keep running in memory if storage is unavailable.
    }
  }
}
