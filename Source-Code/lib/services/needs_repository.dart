import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/community_need.dart';

/// Abstract backend for Community Needs supporting Cloud Firestore and tests.
abstract class NeedsBackend {
  bool get isFirestoreConnected;

  Stream<List<CommunityNeed>> watchNeeds();
  Future<void> saveNeed(CommunityNeed need);
  Future<void> updateNeedStatus(String id, NeedStatus status);
}

/// Live Cloud Firestore backend for the `community_needs` collection.
class FirestoreNeedsBackend implements NeedsBackend {
  FirestoreNeedsBackend({this.collectionPath = 'community_needs'});

  final String collectionPath;

  @override
  bool get isFirestoreConnected => Firebase.apps.isNotEmpty;

  @override
  Stream<List<CommunityNeed>> watchNeeds() {
    if (!isFirestoreConnected) {
      return Stream<List<CommunityNeed>>.value(const []);
    }
    try {
      return FirebaseFirestore.instance
          .collection(collectionPath)
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map((doc) => CommunityNeed.fromFirestore(doc.id, doc.data()))
                .toList(),
          )
          .handleError((_, _) => <CommunityNeed>[]);
    } catch (_) {
      return Stream<List<CommunityNeed>>.value(const []);
    }
  }

  @override
  Future<void> saveNeed(CommunityNeed need) async {
    if (!isFirestoreConnected) return;
    await FirebaseFirestore.instance
        .collection(collectionPath)
        .doc(need.id)
        .set(need.toJson(), SetOptions(merge: true));
  }

  @override
  Future<void> updateNeedStatus(String id, NeedStatus status) async {
    if (!isFirestoreConnected) return;
    await FirebaseFirestore.instance
        .collection(collectionPath)
        .doc(id)
        .set({'status': status.label}, SetOptions(merge: true));
  }
}

/// Coordinates Community Needs reporting, viewing, and status tracking.
class NeedsRepository extends ChangeNotifier {
  NeedsRepository({NeedsBackend? backend})
      : _backend = backend ?? FirestoreNeedsBackend();

  static const _storageKey = 'paint_picker.community_needs';

  final NeedsBackend _backend;
  final List<CommunityNeed> _localNeeds = [];
  bool _loaded = false;

  static final List<CommunityNeed> _seedNeeds = [
    CommunityNeed(
      id: 'need-youth-centre',
      title: 'Sage Paint Pots for Community Library',
      category: 'Wall Paint',
      description:
          'Requesting 4L of low-VOC matte Sage Whisper for a sunlit reading room.',
      location: 'Indiranagar · Bengaluru',
      urgency: NeedUrgency.high,
      status: NeedStatus.open,
      requesterName: 'Ananya Rao',
      requesterEmail: 'ananya@assetra.app',
      createdAtMs: DateTime(2026, 12, 29, 10, 30).millisecondsSinceEpoch,
    ),
    CommunityNeed(
      id: 'need-lighting-consult',
      title: 'Evening Lighting Shade Match',
      category: 'Colour Consult',
      description:
          'Looking for warm ivory recommendations that balance warm tungsten lamps.',
      location: 'Koregaon Park · Pune',
      urgency: NeedUrgency.medium,
      status: NeedStatus.inReview,
      requesterName: 'Vikram Menon',
      requesterEmail: 'vikram@assetra.app',
      createdAtMs: DateTime(2026, 12, 28, 16, 15).millisecondsSinceEpoch,
    ),
    CommunityNeed(
      id: 'need-hallway-finish',
      title: 'Washable Eggshell Trim Sample',
      category: 'Interior Tools',
      description:
          'Need a compact Alabaster trim sample for a high-traffic hallway.',
      location: 'Boat Club · Chennai',
      urgency: NeedUrgency.low,
      status: NeedStatus.fulfilled,
      requesterName: 'Meera Nair',
      requesterEmail: 'meera@assetra.app',
      createdAtMs: DateTime(2026, 12, 27, 9, 0).millisecondsSinceEpoch,
    ),
  ];

  bool get isFirestoreConnected => _backend.isFirestoreConnected;

  List<CommunityNeed> get currentNeeds {
    if (!_loaded && _localNeeds.isEmpty) {
      return List<CommunityNeed>.unmodifiable(_seedNeeds);
    }
    return List<CommunityNeed>.unmodifiable(_localNeeds);
  }

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getStringList(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        _localNeeds
          ..clear()
          ..addAll(raw
              .map((entry) {
                try {
                  final map = Map<String, dynamic>.from(
                    jsonDecode(entry) as Map,
                  );
                  return CommunityNeed.fromFirestore(
                    map['id'] as String,
                    map,
                  );
                } catch (_) {
                  return null;
                }
              })
              .whereType<CommunityNeed>());
      } else {
        _localNeeds
          ..clear()
          ..addAll(_seedNeeds);
      }
    } catch (_) {
      _localNeeds
        ..clear()
        ..addAll(_seedNeeds);
    }
    notifyListeners();
  }

  Stream<List<CommunityNeed>> watchNeeds() {
    if (!isFirestoreConnected) {
      return Stream<List<CommunityNeed>>.value(currentNeeds);
    }
    return _backend.watchNeeds().map((remote) {
      if (remote.isEmpty) return currentNeeds;
      final sorted = [...remote]
        ..sort((a, b) => b.createdAtMs.compareTo(a.createdAtMs));
      return sorted;
    });
  }

  Future<CommunityNeed> submitNeed(CommunityNeed need) async {
    if (!_loaded) await load();
    _localNeeds.removeWhere((existing) => existing.id == need.id);
    _localNeeds.insert(0, need);
    await _persistLocal();
    if (isFirestoreConnected) {
      await _backend.saveNeed(need);
    }
    notifyListeners();
    return need;
  }

  Future<void> updateStatus(String id, NeedStatus status) async {
    if (!_loaded) await load();
    final idx = _localNeeds.indexWhere((item) => item.id == id);
    if (idx != -1) {
      _localNeeds[idx] = _localNeeds[idx].copyWith(status: status);
      await _persistLocal();
    }
    if (isFirestoreConnected) {
      await _backend.updateNeedStatus(id, status);
    }
    notifyListeners();
  }

  Future<void> _persistLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        _storageKey,
        _localNeeds.map((n) => jsonEncode(n.toJson())).toList(),
      );
    } catch (_) {
      // Keep running in memory if storage is unavailable.
    }
  }
}
