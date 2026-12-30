import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/learning_item.dart';

/// Abstract backend for persisting Learning Center progress.
abstract class LearningBackend {
  bool get isFirestoreConnected;

  Future<Set<String>> loadCompletedIds();
  Future<void> saveCompletedIds(Set<String> ids);
}

/// Live Cloud Firestore backend storing learning progress for Assetra studio.
class FirestoreLearningBackend implements LearningBackend {
  FirestoreLearningBackend({
    this.collectionPath = 'learning_progress',
    this.documentId = 'studio_learner',
  });

  final String collectionPath;
  final String documentId;

  @override
  bool get isFirestoreConnected => Firebase.apps.isNotEmpty;

  @override
  Future<Set<String>> loadCompletedIds() async {
    if (!isFirestoreConnected) return <String>{};
    try {
      final doc = await FirebaseFirestore.instance
          .collection(collectionPath)
          .doc(documentId)
          .get();
      final data = doc.data();
      final raw = data?['completedIds'];
      if (raw is List) {
        return raw.map((e) => e.toString()).toSet();
      }
    } catch (_) {
      // Fall back safely to local preferences when offline.
    }
    return <String>{};
  }

  @override
  Future<void> saveCompletedIds(Set<String> ids) async {
    if (!isFirestoreConnected) return;
    await FirebaseFirestore.instance
        .collection(collectionPath)
        .doc(documentId)
        .set({
          'completedIds': ids.toList(),
          'updatedAtMs': DateTime.now().millisecondsSinceEpoch,
        }, SetOptions(merge: true));
  }
}

/// Manages educational resources, tutorials, step tracking, and badges.
class LearningRepository extends ChangeNotifier {
  LearningRepository({LearningBackend? backend})
      : _backend = backend ?? FirestoreLearningBackend();

  static const _completedKey = 'paint_picker.learning_completed';
  static const _stepsKey = 'paint_picker.learning_steps';

  final LearningBackend _backend;
  final Set<String> _completedIds = <String>{};
  final Map<String, Set<int>> _checkedSteps = <String, Set<int>>{};
  bool _loaded = false;

  static const List<LearningItem> catalog = [
    LearningItem(
      id: 'lesson-lrv-daylight',
      title: 'Understanding LRV & Daylight',
      category: 'Colour Science',
      type: LessonType.resource,
      durationMinutes: 4,
      difficulty: 'Beginner',
      summary:
          'Learn how Light Reflectance Value shapes spaciousness across sunny south-facing rooms and shaded hallways.',
      keyTakeaways: [
        'LRV above 70 bounces natural daylight cleanly in compact entries.',
        'Warm ivory bases soften harsh midday glare without turning chalky.',
        'Test swatches vertically next to timber flooring before committing.',
      ],
      steps: [
        'Compare room orientation and peak sunlight hours.',
        'Check LRV ratings between Alabaster and Sage Whisper.',
      ],
    ),
    LearningItem(
      id: 'lesson-low-voc',
      title: 'Eco Low-VOC Mineral Paints',
      category: 'Sustainability',
      type: LessonType.resource,
      durationMinutes: 5,
      difficulty: 'Beginner',
      summary:
          'Guide to selecting breathable mineral and plant-resin coatings safe for libraries, studios, and bedrooms.',
      keyTakeaways: [
        'Zero- and ultra-low-VOC formulas reduce indoor odour and curing time.',
        'Mineral limewash lets heritage brick and lime plaster breathe naturally.',
        'Seal unused tins tightly to preserve community surplus donations.',
      ],
      steps: [
        'Inspect finish labels for VOC g/L threshold below 5 g/L.',
        'Log leftover sealed paint cans into the Assetra catalogue.',
      ],
    ),
    LearningItem(
      id: 'lesson-prep-primer',
      title: 'Wall Prep & Primer Walkthrough',
      category: 'DIY Finish',
      type: LessonType.tutorial,
      durationMinutes: 8,
      difficulty: 'Beginner',
      summary:
          'Follow a clean 3-step plaster check, sanding sequence, and breathable primer coat before rolling colour.',
      keyTakeaways: [
        'Spot-fill hairline plaster cracks and wipe dust with a damp cloth.',
        'Spot-priming patched areas prevents flat-sheen flashing.',
      ],
      steps: [
        'Inspect walls under raking light and fill uneven nail holes.',
        'Lightly sand with 180-grit paper and clear fine dust.',
        'Roll one even mineral primer coat and allow 2 hours dry time.',
      ],
    ),
    LearningItem(
      id: 'lesson-brush-care',
      title: 'Shared Brush & Roller Care',
      category: 'Community Studio',
      type: LessonType.tutorial,
      durationMinutes: 6,
      difficulty: 'Intermediate',
      summary:
          'Extend the lifespan of shared community brushes, rollers, and trays using low-water sediment settling.',
      keyTakeaways: [
        'Comb excess paint off roller sleeves before soaking.',
        'Let wash water settle overnight so pigment can be disposed safely.',
      ],
      steps: [
        'Scrape leftover paint back into the tin with a 5-in-1 tool.',
        'Rinse bristles gently at the ferrule and comb fibres straight.',
        'Hang brushes vertically until completely dry before lending.',
      ],
    ),
    LearningItem(
      id: 'lesson-undertone-pairing',
      title: 'Undertone Pairing With Timber',
      category: 'Colour Science',
      type: LessonType.resource,
      durationMinutes: 5,
      difficulty: 'Intermediate',
      summary:
          'Balance yellow-ochre wood grains and terracotta tiles against sage greens, brushed brass, and crisp trim.',
      keyTakeaways: [
        'Muted botanical greens cool down honey-toned oak cabinetry.',
        'Satin warm ivory on skirting creates crisp botanical contrast.',
      ],
      steps: [
        'Place swatch cards beside cabinet samples under evening bulbs.',
        'Check trim reflection against wall finish before final mix.',
      ],
    ),
    LearningItem(
      id: 'lesson-evening-lighting',
      title: 'Evening Lighting Accent Wall',
      category: 'DIY Finish',
      type: LessonType.tutorial,
      durationMinutes: 7,
      difficulty: 'Intermediate',
      summary:
          'Cut clean edges along recessed corners and layer matte pigment so deep forest walls stay velvety at night.',
      keyTakeaways: [
        'Use an angled 2-inch sash brush for crisp architectural corners.',
        'Maintain a wet W-pattern edge to eliminate lap marks in matte paint.',
      ],
      steps: [
        'Tape trim edges cleanly and cut in a 3-inch perimeter ribbon.',
        'Roll interlocking W sections while maintaining a wet edge.',
        'Evaluate drying coverage using Evening mode in Room Preview.',
      ],
    ),
  ];

  static const List<AchievementBadge> badges = [
    AchievementBadge(
      id: 'badge-first-step',
      title: 'First Swatch Scholar',
      description: 'Complete your first resource guide or tutorial.',
      kind: BadgeKind.scholar,
      requirementText: '1+ lesson completed',
    ),
    AchievementBadge(
      id: 'badge-tutorial-pro',
      title: 'Finish Artisan',
      description: 'Finish at least 2 hands-on Assetra tutorials.',
      kind: BadgeKind.brush,
      requirementText: '2+ tutorials completed',
    ),
    AchievementBadge(
      id: 'badge-colour-scientist',
      title: 'Colour Scientist',
      description: 'Master all Colour Science resources in the studio.',
      kind: BadgeKind.science,
      requirementText: 'All Colour Science guides',
    ),
    AchievementBadge(
      id: 'badge-eco-steward',
      title: 'Eco Steward',
      description: 'Complete sustainable materials and tool care lessons.',
      kind: BadgeKind.eco,
      requirementText: 'Low-VOC + Brush Care',
    ),
    AchievementBadge(
      id: 'badge-master',
      title: 'Assetra Master',
      description: 'Complete the entire Learning Center curriculum.',
      kind: BadgeKind.trophy,
      requirementText: '100% curriculum completed',
    ),
  ];

  bool get isFirestoreConnected => _backend.isFirestoreConnected;
  Set<String> get completedIds => Set<String>.unmodifiable(_completedIds);
  int get totalCount => catalog.length;
  int get completedCount =>
      catalog.where((item) => _completedIds.contains(item.id)).length;
  double get progressRatio => totalCount == 0 ? 0.0 : completedCount / totalCount;

  int get completedTutorialsCount => catalog
      .where(
        (item) =>
            item.type == LessonType.tutorial &&
            _completedIds.contains(item.id),
      )
      .length;

  int get completedMinutes => catalog
      .where((item) => _completedIds.contains(item.id))
      .fold<int>(0, (total, item) => total + item.durationMinutes);

  bool isLessonCompleted(String id) => _completedIds.contains(id);

  Set<int> checkedStepsFor(String lessonId) =>
      Set<int>.unmodifiable(_checkedSteps[lessonId] ?? const <int>{});

  bool isBadgeUnlocked(String badgeId) =>
      unlockedBadgeIds.contains(badgeId);

  Set<String> get unlockedBadgeIds {
    final unlocked = <String>{};
    if (completedCount >= 1) unlocked.add('badge-first-step');
    if (completedTutorialsCount >= 2) unlocked.add('badge-tutorial-pro');

    final colourScienceIds = catalog
        .where((item) => item.category == 'Colour Science')
        .map((item) => item.id);
    if (colourScienceIds.every(_completedIds.contains)) {
      unlocked.add('badge-colour-scientist');
    }

    if (_completedIds.contains('lesson-low-voc') &&
        _completedIds.contains('lesson-brush-care')) {
      unlocked.add('badge-eco-steward');
    }

    if (totalCount > 0 && completedCount == totalCount) {
      unlocked.add('badge-master');
    }
    return unlocked;
  }

  int get unlockedBadgeCount => unlockedBadgeIds.length;

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedCompleted = prefs.getStringList(_completedKey);
      if (savedCompleted != null) {
        _completedIds.addAll(savedCompleted);
      }
      final rawSteps = prefs.getString(_stepsKey);
      if (rawSteps != null && rawSteps.isNotEmpty) {
        final decoded = Map<String, dynamic>.from(jsonDecode(rawSteps) as Map);
        for (final entry in decoded.entries) {
          final indices = (entry.value as List)
              .map((v) => (v as num).toInt())
              .toSet();
          _checkedSteps[entry.key] = indices;
        }
      }
    } catch (_) {
      // Keep running with in-memory progress if storage fails.
    }

    if (isFirestoreConnected) {
      final remote = await _backend.loadCompletedIds();
      _completedIds.addAll(remote);
    }
    notifyListeners();
  }

  Future<List<AchievementBadge>> toggleStep(
    String lessonId,
    int stepIndex,
  ) async {
    if (!_loaded) await load();
    final beforeBadges = unlockedBadgeIds;
    final steps = Set<int>.from(_checkedSteps[lessonId] ?? const <int>{});
    if (steps.contains(stepIndex)) {
      steps.remove(stepIndex);
    } else {
      steps.add(stepIndex);
    }
    _checkedSteps[lessonId] = steps;

    final item = catalog.firstWhere(
      (e) => e.id == lessonId,
      orElse: () => catalog.first,
    );
    if (item.steps.isNotEmpty && steps.length >= item.steps.length) {
      _completedIds.add(lessonId);
    }
    await _persist();
    notifyListeners();
    return _newlyUnlocked(beforeBadges);
  }

  Future<List<AchievementBadge>> toggleLessonComplete(String lessonId) async {
    if (!_loaded) await load();
    final beforeBadges = unlockedBadgeIds;
    if (_completedIds.contains(lessonId)) {
      _completedIds.remove(lessonId);
    } else {
      _completedIds.add(lessonId);
      final item = catalog.firstWhere(
        (e) => e.id == lessonId,
        orElse: () => catalog.first,
      );
      _checkedSteps[lessonId] = {
        for (var i = 0; i < item.steps.length; i++) i,
      };
    }
    await _persist();
    notifyListeners();
    return _newlyUnlocked(beforeBadges);
  }

  List<AchievementBadge> _newlyUnlocked(Set<String> beforeIds) {
    final afterIds = unlockedBadgeIds;
    final gainedIds = afterIds.difference(beforeIds);
    return badges.where((b) => gainedIds.contains(b.id)).toList();
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_completedKey, _completedIds.toList());
      await prefs.setString(
        _stepsKey,
        jsonEncode({
          for (final entry in _checkedSteps.entries)
            entry.key: entry.value.toList(),
        }),
      );
    } catch (_) {
      // Keep running in memory if storage fails.
    }
    if (isFirestoreConnected) {
      await _backend.saveCompletedIds(_completedIds);
    }
  }
}
