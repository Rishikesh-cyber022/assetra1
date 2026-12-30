import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_notification.dart';

/// Abstract backend for notifications and read/unread persistence.
abstract class NotificationsBackend {
  bool get isFirestoreConnected;

  Stream<List<AppNotification>> watchNotifications();
  Future<void> saveReadState(String id, bool isRead);
  Future<void> markAllRead(List<String> ids);
}

/// Live Cloud Firestore backend for the `app_notifications` collection.
class FirestoreNotificationsBackend implements NotificationsBackend {
  FirestoreNotificationsBackend({this.collectionPath = 'app_notifications'});

  final String collectionPath;

  @override
  bool get isFirestoreConnected => Firebase.apps.isNotEmpty;

  @override
  Stream<List<AppNotification>> watchNotifications() {
    if (!isFirestoreConnected) {
      return Stream<List<AppNotification>>.value(const []);
    }
    try {
      return FirebaseFirestore.instance
          .collection(collectionPath)
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map((doc) => AppNotification.fromFirestore(doc.id, doc.data()))
                .toList(),
          )
          .handleError((_, _) => <AppNotification>[]);
    } catch (_) {
      return Stream<List<AppNotification>>.value(const []);
    }
  }

  @override
  Future<void> saveReadState(String id, bool isRead) async {
    if (!isFirestoreConnected) return;
    await FirebaseFirestore.instance
        .collection(collectionPath)
        .doc(id)
        .set({'isRead': isRead}, SetOptions(merge: true));
  }

  @override
  Future<void> markAllRead(List<String> ids) async {
    if (!isFirestoreConnected) return;
    final batch = FirebaseFirestore.instance.batch();
    for (final id in ids) {
      final ref = FirebaseFirestore.instance.collection(collectionPath).doc(id);
      batch.set(ref, {'isRead': true}, SetOptions(merge: true));
    }
    await batch.commit();
  }
}

/// Coordinates asset updates, community requests, alerts, and read status.
class NotificationsRepository extends ChangeNotifier {
  NotificationsRepository({NotificationsBackend? backend})
      : _backend = backend ?? FirestoreNotificationsBackend();

  static const _storageKey = 'paint_picker.notifications_v1';

  final NotificationsBackend _backend;
  final List<AppNotification> _notifications = [];
  bool _loaded = false;

  static final List<AppNotification> _seedNotifications = [
    AppNotification(
      id: 'notif-asset-1',
      title: 'Botanical Forest Stock Refreshed',
      message:
          '4L matte mineral finish marked Available at Indiranagar Studio Hub.',
      category: NotificationCategory.assetUpdate,
      location: 'Indiranagar · Bengaluru',
      isRead: false,
      timestampMs: DateTime(2026, 12, 30, 12, 30).millisecondsSinceEpoch,
    ),
    AppNotification(
      id: 'notif-request-1',
      title: 'New Request: Sage Paint Pots',
      message:
          'Ananya Rao requested 4L of low-VOC Sage Whisper for the Youth Library.',
      category: NotificationCategory.communityRequest,
      location: 'Indiranagar · Bengaluru',
      isRead: false,
      timestampMs: DateTime(2026, 12, 30, 11, 15).millisecondsSinceEpoch,
    ),
    AppNotification(
      id: 'notif-alert-1',
      title: 'Humidity Advisory for Exterior Coats',
      message:
          'Evening humidity above 75% expected; extend exterior primer curing to 4h.',
      category: NotificationCategory.importantAlert,
      location: 'Bengaluru Region',
      isRead: false,
      isUrgent: true,
      timestampMs: DateTime(2026, 12, 30, 9, 45).millisecondsSinceEpoch,
    ),
    AppNotification(
      id: 'notif-request-2',
      title: 'Lighting Shade Consult Moved to In Review',
      message:
          'Vikram Menon matched warm ivory swatches for the evening tungsten hall.',
      category: NotificationCategory.communityRequest,
      location: 'Koregaon Park · Pune',
      isRead: false,
      timestampMs: DateTime(2026, 12, 29, 18, 20).millisecondsSinceEpoch,
    ),
    AppNotification(
      id: 'notif-asset-2',
      title: 'Warm Terracotta Glow Low Stock',
      message:
          'Only 1L sample remaining at Koramangala Hub; restock scheduled soon.',
      category: NotificationCategory.assetUpdate,
      location: 'Koramangala · Bengaluru',
      isRead: true,
      timestampMs: DateTime(2026, 12, 29, 14, 10).millisecondsSinceEpoch,
    ),
    AppNotification(
      id: 'notif-alert-2',
      title: 'Shared Roller & Brush Cleaning Protocol',
      message:
          'Allow mineral wash sediment to settle overnight before studio return.',
      category: NotificationCategory.importantAlert,
      location: 'All Assetra Studios',
      isRead: true,
      isUrgent: true,
      timestampMs: DateTime(2026, 12, 28, 16, 0).millisecondsSinceEpoch,
    ),
  ];

  bool get isFirestoreConnected => _backend.isFirestoreConnected;

  List<AppNotification> get currentNotifications {
    if (!_loaded && _notifications.isEmpty) {
      return List<AppNotification>.unmodifiable(_seedNotifications);
    }
    return List<AppNotification>.unmodifiable(_notifications);
  }

  int get unreadCount =>
      currentNotifications.where((n) => !n.isRead).length;

  int get readCount => currentNotifications.where((n) => n.isRead).length;

  int countForCategory(NotificationCategory category) =>
      currentNotifications.where((n) => n.category == category).length;

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getStringList(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        _notifications
          ..clear()
          ..addAll(raw
              .map((entry) {
                try {
                  final map = Map<String, dynamic>.from(
                    jsonDecode(entry) as Map,
                  );
                  return AppNotification.fromFirestore(
                    map['id'] as String? ?? 'notif',
                    map,
                  );
                } catch (_) {
                  return null;
                }
              })
              .whereType<AppNotification>());
      } else {
        _notifications
          ..clear()
          ..addAll(_seedNotifications);
      }
    } catch (_) {
      _notifications
        ..clear()
        ..addAll(_seedNotifications);
    }
    notifyListeners();
  }

  Stream<List<AppNotification>> watchNotifications() {
    if (!isFirestoreConnected) {
      return Stream<List<AppNotification>>.value(currentNotifications);
    }
    return _backend.watchNotifications().map((remote) {
      if (remote.isEmpty) return currentNotifications;
      final merged = <String, AppNotification>{
        for (final item in currentNotifications) item.id: item,
        for (final item in remote) item.id: item,
      }.values.toList()
        ..sort((a, b) => b.timestampMs.compareTo(a.timestampMs));
      return merged;
    });
  }

  Future<void> setReadStatus(String id, {required bool isRead}) async {
    if (!_loaded) await load();
    final idx = _notifications.indexWhere((item) => item.id == id);
    if (idx != -1) {
      _notifications[idx] = _notifications[idx].copyWith(isRead: isRead);
      await _persistLocal();
    }
    if (isFirestoreConnected) {
      await _backend.saveReadState(id, isRead);
    }
    notifyListeners();
  }

  Future<void> toggleReadStatus(String id) async {
    if (!_loaded) await load();
    final idx = _notifications.indexWhere((item) => item.id == id);
    if (idx == -1) return;
    final nextRead = !_notifications[idx].isRead;
    await setReadStatus(id, isRead: nextRead);
  }

  Future<void> markAllRead() async {
    if (!_loaded) await load();
    final updatedIds = <String>[];
    for (var i = 0; i < _notifications.length; i++) {
      if (!_notifications[i].isRead) {
        updatedIds.add(_notifications[i].id);
        _notifications[i] = _notifications[i].copyWith(isRead: true);
      }
    }
    if (updatedIds.isEmpty) return;
    await _persistLocal();
    if (isFirestoreConnected) {
      await _backend.markAllRead(updatedIds);
    }
    notifyListeners();
  }

  Future<void> _persistLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        _storageKey,
        _notifications.map((n) => jsonEncode(n.toJson())).toList(),
      );
    } catch (_) {
      // Keep running in memory if storage is unavailable.
    }
  }
}
