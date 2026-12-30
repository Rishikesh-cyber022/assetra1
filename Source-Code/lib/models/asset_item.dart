import 'package:flutter/foundation.dart';

import '../models/paint_color.dart';

/// Sorting modes supported by the Asset Listing screen.
enum AssetSortOption {
  featured('Featured'),
  nameAsc('Name (A-Z)'),
  lrvDesc('LRV (High-Low)'),
  priceAsc('Price (Low-High)');

  const AssetSortOption(this.label);

  final String label;
}

/// Structured studio/paint asset model backed by Cloud Firestore or local fallback.
@immutable
class AssetItem {
  const AssetItem({
    required this.id,
    required this.name,
    required this.family,
    required this.hex,
    required this.finish,
    required this.lrv,
    required this.price,
    required this.roomId,
    this.imageUrl,
    this.isFeatured = false,
    this.isCustom = false,
  });

  final String id;
  final String name;
  final String family;
  final String hex;
  final String finish;
  final int lrv;
  final double price;
  final String roomId;
  final String? imageUrl;
  final bool isFeatured;
  final bool isCustom;

  PaintColor toPaintColor() => PaintColor(
        id: id,
        name: name,
        family: family,
        hex: hex,
        finish: finish,
        lrv: lrv,
        isCustom: isCustom,
      );

  RoomKind resolveRoom() {
    return kRooms.firstWhere(
      (r) => r.id == roomId,
      orElse: () => kRooms.first,
    );
  }

  factory AssetItem.fromFirestore(String id, Map<String, dynamic> data) {
    final rawPrice = data['price'];
    final parsedPrice = rawPrice is num ? rawPrice.toDouble() : 48.0;
    final rawLrv = data['lrv'];
    final parsedLrv = rawLrv is num ? rawLrv.round().clamp(1, 99) : 50;

    return AssetItem(
      id: id,
      name: (data['name'] as String?)?.trim().isNotEmpty == true
          ? (data['name'] as String).trim()
          : 'Studio Shade',
      family: (data['family'] as String?)?.trim().isNotEmpty == true
          ? (data['family'] as String).trim()
          : 'Neutrals',
      hex: (data['hex'] as String?)?.trim().isNotEmpty == true
          ? (data['hex'] as String).trim()
          : '#F5F1E8',
      finish: (data['finish'] as String?)?.trim().isNotEmpty == true
          ? (data['finish'] as String).trim()
          : 'Matte',
      lrv: parsedLrv,
      price: parsedPrice,
      roomId: (data['roomId'] as String?) ?? 'living',
      imageUrl: data['imageUrl'] as String?,
      isFeatured: data['isFeatured'] as bool? ?? false,
      isCustom: data['isCustom'] as bool? ?? false,
    );
  }

  factory AssetItem.fromPaintColor(
    PaintColor color, {
    required int index,
  }) {
    final room = kRooms[index % kRooms.length];
    final basePrice = switch (color.finish) {
      'Gloss' => 64.0,
      'Satin' => 58.0,
      'Eggshell' => 52.0,
      _ => 46.0,
    };
    final price = basePrice + ((index % 4) * 4);
    return AssetItem(
      id: color.id,
      name: color.name,
      family: color.family,
      hex: color.hex,
      finish: color.finish,
      lrv: color.lrv,
      price: price,
      roomId: room.id,
      isFeatured: index < 6 || color.isCustom,
      isCustom: color.isCustom,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'family': family,
        'hex': hex,
        'finish': finish,
        'lrv': lrv,
        'price': price,
        'roomId': roomId,
        'imageUrl': imageUrl,
        'isFeatured': isFeatured,
        'isCustom': isCustom,
      };
}
