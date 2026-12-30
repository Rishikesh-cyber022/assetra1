import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../models/asset_item.dart';
import '../state/home_state.dart';

/// Abstract backend so [AssetRepository] works with live Cloud Firestore and tests.
abstract class AssetBackend {
  bool get isFirestoreConnected;

  Stream<List<AssetItem>> watchAssets();
  Future<List<AssetItem>> fetchAssets();
  Future<void> createAsset(AssetItem item);
  Future<void> updateAsset(AssetItem item);
  Future<void> deleteAsset(String id);
  Future<String> uploadAssetImage(XFile file, {required String assetId});
}

/// Live Cloud Firestore & Firebase Storage backend for the `assets` collection.
class FirestoreAssetBackend implements AssetBackend {
  FirestoreAssetBackend({this.collectionPath = 'assets'});

  final String collectionPath;

  @override
  bool get isFirestoreConnected => Firebase.apps.isNotEmpty;

  @override
  Stream<List<AssetItem>> watchAssets() {
    if (!isFirestoreConnected) {
      return Stream<List<AssetItem>>.value(const []);
    }
    try {
      return FirebaseFirestore.instance
          .collection(collectionPath)
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map((doc) => AssetItem.fromFirestore(doc.id, doc.data()))
                .toList(),
          )
          .handleError((_, _) => <AssetItem>[]);
    } catch (_) {
      return Stream<List<AssetItem>>.value(const []);
    }
  }

  @override
  Future<List<AssetItem>> fetchAssets() async {
    if (!isFirestoreConnected) return const [];
    try {
      final snapshot =
          await FirebaseFirestore.instance.collection(collectionPath).get();
      return snapshot.docs
          .map((doc) => AssetItem.fromFirestore(doc.id, doc.data()))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> createAsset(AssetItem item) async {
    if (!isFirestoreConnected) return;
    await FirebaseFirestore.instance
        .collection(collectionPath)
        .doc(item.id)
        .set(item.toJson());
  }

  @override
  Future<void> updateAsset(AssetItem item) async {
    if (!isFirestoreConnected) return;
    await FirebaseFirestore.instance
        .collection(collectionPath)
        .doc(item.id)
        .set(item.toJson(), SetOptions(merge: true));
  }

  @override
  Future<void> deleteAsset(String id) async {
    if (!isFirestoreConnected) return;
    await FirebaseFirestore.instance.collection(collectionPath).doc(id).delete();
  }

  @override
  Future<String> uploadAssetImage(XFile file, {required String assetId}) async {
    if (!isFirestoreConnected) {
      return file.path;
    }
    try {
      final bytes = await file.readAsBytes();
      final rawName =
          file.name.trim().isNotEmpty ? file.name.trim() : 'asset_image.jpg';
      final filename =
          '${DateTime.now().millisecondsSinceEpoch}_${rawName.replaceAll(' ', '_')}';
      final ref = FirebaseStorage.instance.ref('assets/$assetId/$filename');
      await ref.putData(bytes);
      return await ref.getDownloadURL();
    } catch (_) {
      // Fallback gracefully if Storage bucket isn't provisioned yet.
      return file.path;
    }
  }
}

/// Coordinates Firebase asset listings, image uploads, and local state sync.
class AssetRepository extends ChangeNotifier {
  AssetRepository({AssetBackend? backend})
      : _backend = backend ?? FirestoreAssetBackend();

  final AssetBackend _backend;
  final List<AssetItem> _localCreated = [];
  final Map<String, AssetItem> _localOverrides = {};
  final Set<String> _localDeletedIds = {};

  bool get isFirestoreConnected => _backend.isFirestoreConnected;

  Stream<List<AssetItem>> watchAssets(HomeState state) {
    final fallback = buildFallbackAssets(state);
    if (!isFirestoreConnected) {
      return Stream<List<AssetItem>>.value(_applyLocalMutations(fallback));
    }
    return _backend.watchAssets().map(
          (remote) => _applyLocalMutations(remote.isEmpty ? fallback : remote),
        );
  }

  Future<List<AssetItem>> fetchAssets(HomeState state) async {
    final remote = await _backend.fetchAssets();
    final base = remote.isNotEmpty ? remote : buildFallbackAssets(state);
    return _applyLocalMutations(base);
  }

  Future<String> uploadAssetImage(XFile file, {required String assetId}) =>
      _backend.uploadAssetImage(file, assetId: assetId);

  Future<AssetItem> createAsset(AssetItem item) async {
    _localDeletedIds.remove(item.id);
    _localCreated.removeWhere((existing) => existing.id == item.id);
    _localCreated.insert(0, item);
    if (isFirestoreConnected) {
      await _backend.createAsset(item);
    }
    notifyListeners();
    return item;
  }

  Future<AssetItem> updateAsset(AssetItem updated) async {
    final createdIdx =
        _localCreated.indexWhere((existing) => existing.id == updated.id);
    if (createdIdx != -1) {
      _localCreated[createdIdx] = updated;
    } else {
      _localOverrides[updated.id] = updated;
    }
    _localDeletedIds.remove(updated.id);
    if (isFirestoreConnected) {
      await _backend.updateAsset(updated);
    }
    notifyListeners();
    return updated;
  }

  Future<void> deleteAsset(String id, {HomeState? state}) async {
    _localDeletedIds.add(id);
    _localCreated.removeWhere((existing) => existing.id == id);
    _localOverrides.remove(id);
    if (isFirestoreConnected) {
      await _backend.deleteAsset(id);
    }
    if (state != null && state.customColors.any((c) => c.id == id)) {
      state.deleteCustomColor(id);
    }
    notifyListeners();
  }

  List<AssetItem> buildFallbackAssets(HomeState state) {
    final colors = state.allColors;
    final list = [
      for (var i = 0; i < colors.length; i++)
        AssetItem.fromPaintColor(
          colors[i],
          index: i,
          ownerName: state.userName,
          ownerEmail: state.userEmail,
          ownerPhone: state.userPhone,
        ),
    ];
    return _applyLocalMutations(list);
  }

  List<AssetItem> _applyLocalMutations(List<AssetItem> items) {
    final seenIds = <String>{};
    final merged = <AssetItem>[];

    for (final created in _localCreated) {
      if (!_localDeletedIds.contains(created.id) && seenIds.add(created.id)) {
        merged.add(_localOverrides[created.id] ?? created);
      }
    }
    for (final item in items) {
      if (!_localDeletedIds.contains(item.id) && seenIds.add(item.id)) {
        merged.add(_localOverrides[item.id] ?? item);
      }
    }
    return merged;
  }
}
