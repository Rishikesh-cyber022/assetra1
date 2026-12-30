import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/paint_catalog.dart';
import '../models/paint_color.dart';

/// A single tracked user activity entry surfaced on the Home dashboard.
@immutable
class ActivityItem {
  const ActivityItem({
    required this.id,
    required this.title,
    required this.category,
    required this.timestampMs,
    this.hex,
  });

  final String id;
  final String title;
  final String category;
  final int timestampMs;
  final String? hex;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'timestampMs': timestampMs,
        'hex': hex,
      };

  factory ActivityItem.fromJson(Map<String, dynamic> json) => ActivityItem(
        id: json['id'] as String,
        title: json['title'] as String,
        category: json['category'] as String? ?? 'Studio',
        timestampMs: json['timestampMs'] as int? ?? 0,
        hex: json['hex'] as String?,
      );
}

/// Holds the user's paint selection, preview settings and saved home palette.
class HomeState extends ChangeNotifier {
  static const _keyFavourites = 'paint_picker.favourites';
  static const _keyRooms = 'paint_picker.rooms';
  static const _keyCustom = 'paint_picker.custom';
  static const _keySettings = 'paint_picker.settings';
  static const _keyAuth = 'paint_picker.auth';
  static const _keyOnboarding = 'paint_picker.onboarding';
  static const _keyActivities = 'paint_picker.activities';
  static const _keyUnreadCount = 'paint_picker.unread_notifications';

  PaintColor _selectedColor = kPaintCatalog.first;
  RoomKind _room = kRooms.first;
  Lighting _lighting = Lighting.day;
  bool _showTrim = true;
  bool _compare = false;
  bool _hasSeenOnboarding = false;
  bool _isSignedIn = false;
  bool _isGuest = false;
  String? _userEmail;
  String? _userName;
  String? _userPhone;
  int _unreadNotifications = 1;

  List<String> _favourites = [];
  final Map<String, PaintColor> _roomColors = {};
  final List<PaintColor> _customColors = [];
  final List<ActivityItem> _activities = [];

  PaintColor get selectedColor => _selectedColor;
  RoomKind get room => _room;
  Lighting get lighting => _lighting;
  bool get showTrim => _showTrim;
  bool get compare => _compare;
  bool get hasSeenOnboarding => _hasSeenOnboarding;
  bool get isSignedIn => _isSignedIn;
  bool get isGuest => _isGuest;
  String? get userEmail => _userEmail;
  String? get userName => _userName;
  String? get userPhone => _userPhone;
  int get unreadNotifications => _unreadNotifications;
  List<String> get favourites => List.unmodifiable(_favourites);
  Map<String, PaintColor> get roomColors => Map.unmodifiable(_roomColors);
  List<PaintColor> get customColors => List.unmodifiable(_customColors);
  List<ActivityItem> get activities => List.unmodifiable(_activities);

  List<PaintColor> get allColors => [..._customColors, ...kPaintCatalog];

  List<PaintColor> get favouriteColors => _favourites
      .map((id) => colorById(id))
      .whereType<PaintColor>()
      .toList();

  int get paintedRoomCount => _roomColors.length;

  int? get averagePaintedLrv {
    if (_roomColors.isEmpty) return null;
    final total = _roomColors.values.fold<int>(0, (sum, c) => sum + c.lrv);
    return (total / _roomColors.length).round();
  }

  PaintColor? colorById(String id) {
    for (final color in allColors) {
      if (color.id == id) return color;
    }
    return null;
  }

  PaintColor? colorForRoom(String roomId) => _roomColors[roomId];

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();

    _favourites = prefs.getStringList(_keyFavourites) ?? [];

    final customJson = prefs.getStringList(_keyCustom) ?? [];
    _customColors
      ..clear()
      ..addAll(customJson
          .map((s) => _tryDecodeColor(s))
          .whereType<PaintColor>());

    final roomJson = prefs.getString(_keyRooms);
    _roomColors.clear();
    if (roomJson != null && roomJson.isNotEmpty) {
      try {
        final decoded = Map<String, dynamic>.from(
          jsonDecode(roomJson) as Map,
        );
        decoded.forEach((key, value) {
          if (value is Map<String, dynamic>) {
            _roomColors[key] = PaintColor.fromJson(value);
          }
        });
      } catch (_) {
        // Ignore malformed saved data and start with a clean home plan.
      }
    }

    final settings = prefs.getString(_keySettings);
    if (settings != null && settings.isNotEmpty) {
      try {
        final map = Map<String, dynamic>.from(
          jsonDecode(settings) as Map,
        );
        final rawSelected = map['selected'];
        PaintColor? saved;
        if (rawSelected is Map<String, dynamic>) {
          saved = PaintColor.fromJson(rawSelected);
        } else if (rawSelected is Map) {
          saved = PaintColor.fromJson(Map<String, dynamic>.from(rawSelected));
        } else if (rawSelected is String) {
          saved = _tryDecodeColor(rawSelected);
        }
        if (saved != null) _selectedColor = saved;
        final roomId = map['room'] as String?;
        final match = kRooms.where((r) => r.id == roomId);
        if (match.isNotEmpty) _room = match.first;
        _lighting = Lighting.values.asNameMap()[map['lighting']] ?? Lighting.day;
        _showTrim = map['showTrim'] as bool? ?? true;
      } catch (_) {
        // Ignore malformed settings.
      }
    }

    _hasSeenOnboarding = prefs.getBool(_keyOnboarding) ?? false;
    _unreadNotifications = prefs.getInt(_keyUnreadCount) ?? 1;

    final activitiesJson = prefs.getStringList(_keyActivities) ?? [];
    _activities
      ..clear()
      ..addAll(activitiesJson
          .map((s) {
            try {
              return ActivityItem.fromJson(
                jsonDecode(s) as Map<String, dynamic>,
              );
            } catch (_) {
              return null;
            }
          })
          .whereType<ActivityItem>());

    final authJson = prefs.getString(_keyAuth);
    if (authJson != null && authJson.isNotEmpty) {
      try {
        final authMap = Map<String, dynamic>.from(
          jsonDecode(authJson) as Map,
        );
        _isSignedIn = authMap['signedIn'] as bool? ?? false;
        _isGuest = authMap['guest'] as bool? ?? false;
        _userEmail = authMap['email'] as String?;
        _userName = authMap['name'] as String?;
        _userPhone = authMap['phone'] as String?;
      } catch (_) {
        // Ignore malformed auth session.
      }
    }

    notifyListeners();
  }

  void completeOnboarding() {
    _hasSeenOnboarding = true;
    notifyListeners();
    _persist();
  }

  void signIn(String email, {String? name, String? phone}) {
    _isSignedIn = true;
    _isGuest = false;
    _userEmail = email.trim();
    _userName = name?.trim().isEmpty == true ? null : name?.trim();
    _userPhone = phone?.trim().isEmpty == true ? null : phone?.trim();
    _recordActivity(
      title: 'Signed in to Assetra Studio',
      category: 'Account',
    );
    notifyListeners();
    _persist();
  }

  void continueAsGuest() {
    _isSignedIn = true;
    _isGuest = true;
    _userEmail = null;
    _userName = null;
    _userPhone = null;
    notifyListeners();
    _persist();
  }

  void signOut() {
    _isSignedIn = false;
    _isGuest = false;
    _userEmail = null;
    _userName = null;
    _userPhone = null;
    notifyListeners();
    _persist();
  }

  void markNotificationsRead() {
    if (_unreadNotifications == 0) return;
    _unreadNotifications = 0;
    notifyListeners();
    _persist();
  }

  void selectColor(PaintColor color) {
    _selectedColor = color;
    notifyListeners();
    _persist();
  }

  void selectRoom(RoomKind room) {
    _room = room;
    final saved = _roomColors[room.id];
    if (saved == null || saved.hex == _selectedColor.hex) {
      _compare = false;
    }
    notifyListeners();
    _persist();
  }

  void setLighting(Lighting lighting) {
    _lighting = lighting;
    notifyListeners();
    _persist();
  }

  void toggleTrim() {
    _showTrim = !_showTrim;
    notifyListeners();
    _persist();
  }

  void toggleCompare() {
    _compare = !_compare;
    notifyListeners();
  }

  void toggleFavourite(String colorId) {
    if (_favourites.contains(colorId)) {
      _favourites.remove(colorId);
    } else {
      _favourites.add(colorId);
      final color = colorById(colorId);
      if (color != null) {
        _recordActivity(
          title: 'Saved ${color.name} to favourites',
          category: 'Favourite',
          hex: color.hex,
        );
      }
    }
    notifyListeners();
    _persist();
  }

  bool isFavourite(String colorId) => _favourites.contains(colorId);

  void assignColorToRoom(RoomKind room, PaintColor color) {
    _roomColors[room.id] = color;
    _selectedColor = color;
    _room = room;
    _recordActivity(
      title: 'Painted ${room.name} with ${color.name}',
      category: 'Room',
      hex: color.hex,
    );
    notifyListeners();
    _persist();
  }

  void clearRoom(String roomId) {
    _roomColors.remove(roomId);
    final roomMatch = kRooms.where((r) => r.id == roomId);
    final roomName = roomMatch.isNotEmpty ? roomMatch.first.name : roomId;
    _recordActivity(
      title: 'Cleared colour from $roomName',
      category: 'Room',
    );
    notifyListeners();
    _persist();
  }

  /// Creates (or updates) a custom colour from a hex string and selects it.
  PaintColor addCustomColor({
    required String name,
    required String hex,
    String finish = 'Matte',
  }) {
    final normalized = PaintColor.toHex(PaintColor.colorFromHex(hex));
    final cleanName = name.trim().isEmpty ? 'My Colour' : name.trim();
    final existingIndex = _customColors.indexWhere((c) => c.hex == normalized);
    if (existingIndex != -1) {
      final updated = _customColors[existingIndex].copyWith(
        name: cleanName,
        finish: finish,
      );
      _customColors[existingIndex] = updated;
      _selectedColor = updated;
      _recordActivity(
        title: 'Updated custom shade ${updated.name}',
        category: 'Custom Mix',
        hex: updated.hex,
      );
      notifyListeners();
      _persist();
      return updated;
    }

    final luminance = PaintColor.colorFromHex(normalized).computeLuminance();
    final color = PaintColor(
      id: 'custom-${DateTime.now().microsecondsSinceEpoch}',
      name: cleanName,
      family: 'Custom',
      hex: normalized,
      finish: finish,
      lrv: (luminance * 100).round().clamp(1, 99),
      isCustom: true,
    );
    _customColors.insert(0, color);
    _selectedColor = color;
    _recordActivity(
      title: 'Mixed custom shade ${color.name}',
      category: 'Custom Mix',
      hex: color.hex,
    );
    notifyListeners();
    _persist();
    return color;
  }

  void deleteCustomColor(String id) {
    final match = _customColors.where((c) => c.id == id);
    final name = match.isNotEmpty ? match.first.name : 'Custom shade';
    _customColors.removeWhere((c) => c.id == id);
    _favourites.remove(id);
    if (_selectedColor.id == id) _selectedColor = kPaintCatalog.first;
    _roomColors.removeWhere((_, value) => value.id == id);
    _recordActivity(
      title: 'Removed custom shade $name',
      category: 'Custom Mix',
    );
    notifyListeners();
    _persist();
  }

  void _recordActivity({
    required String title,
    required String category,
    String? hex,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    _activities.insert(
      0,
      ActivityItem(
        id: 'act-$now-${_activities.length}',
        title: title,
        category: category,
        timestampMs: now,
        hex: hex,
      ),
    );
    if (_activities.length > 15) {
      _activities.removeRange(15, _activities.length);
    }
    _unreadNotifications = (_unreadNotifications + 1).clamp(0, 99);
  }

  PaintColor? _tryDecodeColor(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      return PaintColor.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_keyFavourites, _favourites);
      await prefs.setStringList(
        _keyCustom,
        _customColors.map((c) => jsonEncode(c.toJson())).toList(),
      );
      await prefs.setString(
        _keyRooms,
        jsonEncode(
          _roomColors.map((key, value) => MapEntry(key, value.toJson())),
        ),
      );
      await prefs.setString(
        _keySettings,
        jsonEncode({
          'selected': _selectedColor.toJson(),
          'room': _room.id,
          'lighting': _lighting.name,
          'showTrim': _showTrim,
        }),
      );
      await prefs.setBool(_keyOnboarding, _hasSeenOnboarding);
      await prefs.setInt(_keyUnreadCount, _unreadNotifications);
      await prefs.setStringList(
        _keyActivities,
        _activities.map((a) => jsonEncode(a.toJson())).toList(),
      );
      await prefs.setString(
        _keyAuth,
        jsonEncode({
          'signedIn': _isSignedIn,
          'guest': _isGuest,
          'email': _userEmail,
          'name': _userName,
          'phone': _userPhone,
        }),
      );
    } catch (_) {
      // Storage may be unavailable in some environments; keep working in memory.
    }
  }
}
