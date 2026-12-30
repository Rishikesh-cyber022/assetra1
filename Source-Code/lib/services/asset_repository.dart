import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/asset_item.dart';
import '../state/home_state.dart';

/// Abstract backend so [AssetRepository] works with live Cloud Firestore and tests.
abstract class AssetBackend {
  bool get isFirestoreConnected;

  Stream<List<AssetItem>> watchAssets();
  Future<List<AssetItem>> fetchAssets();
}

/// Live Cloud Firestore backend reading the `assets` collection.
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
}

/// Coordinates Firebase asset listings with a deterministic local studio fallback.
class AssetRepository {
  AssetRepository({AssetBackend? backend})
      : _backend = backend ?? FirestoreAssetBackend();

  final AssetBackend _backend;

  bool get isFirestoreConnected => _backend.isFirestoreConnected;

  Stream<List<AssetItem>> watchAssets(HomeState state) {
    final fallback = buildFallbackAssets(state);
    if (!isFirestoreConnected) {
      return Stream<List<AssetItem>>.value(fallback);
    }
    return _backend.watchAssets().map(
          (remote) => remote.isEmpty ? fallback : remote,
        );
  }

  Future<List<AssetItem>> fetchAssets(HomeState state) async {
    final remote = await _backend.fetchAssets();
    if (remote.isNotEmpty) return remote;
    return buildFallbackAssets(state);
  }

  List<AssetItem> buildFallbackAssets(HomeState state) {
    final colors = state.allColors;
    return [
      for (var i = 0; i < colors.length; i++)
        AssetItem.fromPaintColor(colors[i], index: i),
    ];
  }
}
