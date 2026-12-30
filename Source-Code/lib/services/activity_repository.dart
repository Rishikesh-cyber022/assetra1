import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/activity_record.dart';

/// Abstract backend for Activity Tracker logs supporting Firestore and tests.
abstract class ActivityBackend {
  bool get isFirestoreConnected;

  Stream<List<TrackerEntry>> watchEntries();
  Future<void> saveEntry(TrackerEntry entry);
}

/// Live Cloud Firestore backend for the `activity_tracker` collection.
class FirestoreActivityBackend implements ActivityBackend {
  FirestoreActivityBackend({this.collectionPath = 'activity_tracker'});

  final String collectionPath;

  @override
  bool get isFirestoreConnected => Firebase.apps.isNotEmpty;

  @override
  Stream<List<TrackerEntry>> watchEntries() {
    if (!isFirestoreConnected) {
      return Stream<List<TrackerEntry>>.value(const []);
    }
    try {
      return FirebaseFirestore.instance
          .collection(collectionPath)
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map((doc) => TrackerEntry.fromFirestore(doc.id, doc.data()))
                .toList(),
          )
          .handleError((_, _) => <TrackerEntry>[]);
    } catch (_) {
      return Stream<List<TrackerEntry>>.value(const []);
    }
  }

  @override
  Future<void> saveEntry(TrackerEntry entry) async {
    if (!isFirestoreConnected) return;
    await FirebaseFirestore.instance
        .collection(collectionPath)
        .doc(entry.id)
        .set(entry.toJson(), SetOptions(merge: true));
  }
}

/// Coordinates user contributions, completed tasks, volunteer hours, and history.
class ActivityRepository extends ChangeNotifier {
  ActivityRepository({ActivityBackend? backend})
      : _backend = backend ?? FirestoreActivityBackend();

  static const _entriesKey = 'paint_picker.tracker_entries';
  static const _tasksKey = 'paint_picker.tracker_tasks';

  final ActivityBackend _backend;
  final List<TrackerEntry> _entries = [];
  final List<TrackerTask> _tasks = [];
  bool _loaded = false;

  static final List<TrackerEntry> _seedEntries = [
    TrackerEntry(
      id: 'entry-seed-contrib',
      title: 'Shared Sage Whisper Swatch Kit',
      detail: 'Logged matte & eggshell colour samples for community library pick.',
      type: TrackerEntryType.contribution,
      hoursLogged: 0,
      location: 'Indiranagar · Bengaluru',
      timestampMs: DateTime(2026, 12, 29, 11, 0).millisecondsSinceEpoch,
    ),
    TrackerEntry(
      id: 'entry-seed-volunteer',
      title: 'Reading Room Primer Volunteer Shift',
      detail: 'Prepped plaster trim and low-VOC limewash sample strip.',
      type: TrackerEntryType.volunteer,
      hoursLogged: 2.5,
      location: 'Indiranagar · Bengaluru',
      timestampMs: DateTime(2026, 12, 28, 15, 30).millisecondsSinceEpoch,
    ),
  ];

  static final List<TrackerTask> _seedTasks = [
    TrackerTask(
      id: 'task-catalogue-swatch',
      title: 'Catalogue Surplus Sample Pots',
      category: 'Inventory',
      hoursCredit: 1.0,
      completed: true,
      completedAtMs: DateTime(2026, 12, 27, 14, 0).millisecondsSinceEpoch,
    ),
    const TrackerTask(
      id: 'task-low-voc-audit',
      title: 'Verify Low-VOC Studio Labels',
      category: 'Quality Check',
      hoursCredit: 1.5,
      completed: false,
    ),
    const TrackerTask(
      id: 'task-clean-rollers',
      title: 'Clean & Dry Shared Sash Brushes',
      category: 'Volunteer Care',
      hoursCredit: 1.5,
      completed: false,
    ),
    const TrackerTask(
      id: 'task-library-coat',
      title: 'Deliver Primer Kit to Youth Library',
      category: 'Community Drop',
      hoursCredit: 2.0,
      completed: false,
    ),
  ];

  bool get isFirestoreConnected => _backend.isFirestoreConnected;

  List<TrackerEntry> get currentEntries {
    if (!_loaded && _entries.isEmpty) {
      return List<TrackerEntry>.unmodifiable(_seedEntries);
    }
    return List<TrackerEntry>.unmodifiable(_entries);
  }

  List<TrackerTask> get currentTasks {
    if (!_loaded && _tasks.isEmpty) {
      return List<TrackerTask>.unmodifiable(_seedTasks);
    }
    return List<TrackerTask>.unmodifiable(_tasks);
  }

  int get completedTaskCount =>
      currentTasks.where((task) => task.completed).length;

  double get volunteerHoursTotal {
    final loggedHours = currentEntries.fold<double>(
      0.0,
      (total, entry) => total + entry.hoursLogged,
    );
    return loggedHours;
  }

  int get contributionEntriesCount => currentEntries
      .where((entry) => entry.type == TrackerEntryType.contribution)
      .length;

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawEntries = prefs.getStringList(_entriesKey);
      if (rawEntries != null && rawEntries.isNotEmpty) {
        _entries
          ..clear()
          ..addAll(rawEntries
              .map((raw) {
                try {
                  final map = Map<String, dynamic>.from(
                    jsonDecode(raw) as Map,
                  );
                  return TrackerEntry.fromFirestore(
                    map['id'] as String? ?? 'entry',
                    map,
                  );
                } catch (_) {
                  return null;
                }
              })
              .whereType<TrackerEntry>());
      } else {
        _entries
          ..clear()
          ..addAll(_seedEntries);
      }

      final rawTasks = prefs.getStringList(_tasksKey);
      if (rawTasks != null && rawTasks.isNotEmpty) {
        _tasks
          ..clear()
          ..addAll(rawTasks
              .map((raw) {
                try {
                  final map = Map<String, dynamic>.from(
                    jsonDecode(raw) as Map,
                  );
                  return TrackerTask.fromJson(map);
                } catch (_) {
                  return null;
                }
              })
              .whereType<TrackerTask>());
      } else {
        _tasks
          ..clear()
          ..addAll(_seedTasks);
      }
    } catch (_) {
      _entries
        ..clear()
        ..addAll(_seedEntries);
      _tasks
        ..clear()
        ..addAll(_seedTasks);
    }
    notifyListeners();
  }

  Stream<List<TrackerEntry>> watchEntries() {
    if (!isFirestoreConnected) {
      return Stream<List<TrackerEntry>>.value(currentEntries);
    }
    return _backend.watchEntries().map((remote) {
      if (remote.isEmpty) return currentEntries;
      final merged = <String, TrackerEntry>{
        for (final entry in currentEntries) entry.id: entry,
        for (final entry in remote) entry.id: entry,
      }.values.toList()
        ..sort((a, b) => b.timestampMs.compareTo(a.timestampMs));
      return merged;
    });
  }

  Future<TrackerEntry> logEntry(TrackerEntry entry) async {
    if (!_loaded) await load();
    _entries.removeWhere((e) => e.id == entry.id);
    _entries.insert(0, entry);
    await _persist();
    if (isFirestoreConnected) {
      await _backend.saveEntry(entry);
    }
    notifyListeners();
    return entry;
  }

  Future<TrackerTask?> toggleTask(String taskId) async {
    if (!_loaded) await load();
    final idx = _tasks.indexWhere((t) => t.id == taskId);
    if (idx == -1) return null;
    final current = _tasks[idx];
    final nextDone = !current.completed;
    final now = DateTime.now().millisecondsSinceEpoch;
    final updated = current.copyWith(
      completed: nextDone,
      completedAtMs: nextDone ? now : null,
    );
    _tasks[idx] = updated;

    if (nextDone) {
      final entry = TrackerEntry(
        id: 'entry-task-$taskId-$now',
        title: 'Completed: ${current.title}',
        detail: '${current.category} milestone finished',
        type: TrackerEntryType.task,
        hoursLogged: current.hoursCredit,
        location: 'Assetra Studio',
        timestampMs: now,
      );
      _entries.insert(0, entry);
      if (isFirestoreConnected) {
        await _backend.saveEntry(entry);
      }
    }
    await _persist();
    notifyListeners();
    return updated;
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        _entriesKey,
        _entries.map((e) => jsonEncode(e.toJson())).toList(),
      );
      await prefs.setStringList(
        _tasksKey,
        _tasks.map((t) => jsonEncode(t.toJson())).toList(),
      );
    } catch (_) {
      // Keep running in memory when SharedPreferences is unavailable.
    }
  }
}
