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
    this.galleryImages = const [],
    this.description = '',
    this.location = 'Assetra Design Studio',
    this.availability = 'Available',
    this.ownerName = 'Assetra Studio',
    this.ownerEmail = 'studio@assetra.app',
    this.ownerPhone = '+91 98765 00100',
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
  final List<String> galleryImages;
  final String description;
  final String location;
  final String availability;
  final String ownerName;
  final String ownerEmail;
  final String ownerPhone;
  final bool isFeatured;
  final bool isCustom;

  String get effectiveDescription {
    if (description.trim().isNotEmpty) return description.trim();
    return '$name is an architectural $finish finish in the $family collection '
        'with $lrv% light reflectance, curated for ${resolveRoom().name} spaces.';
  }

  List<String> get allImageUrls {
    final urls = <String>[
      if (imageUrl != null && imageUrl!.trim().isNotEmpty) imageUrl!.trim(),
      ...galleryImages.where((u) => u.trim().isNotEmpty),
    ];
    return urls.toSet().toList();
  }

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

  AssetItem copyWith({
    String? name,
    String? family,
    String? hex,
    String? finish,
    int? lrv,
    double? price,
    String? roomId,
    String? imageUrl,
    List<String>? galleryImages,
    String? description,
    String? location,
    String? availability,
    String? ownerName,
    String? ownerEmail,
    String? ownerPhone,
    bool? isFeatured,
  }) {
    return AssetItem(
      id: id,
      name: name ?? this.name,
      family: family ?? this.family,
      hex: hex ?? this.hex,
      finish: finish ?? this.finish,
      lrv: lrv ?? this.lrv,
      price: price ?? this.price,
      roomId: roomId ?? this.roomId,
      imageUrl: imageUrl ?? this.imageUrl,
      galleryImages: galleryImages ?? this.galleryImages,
      description: description ?? this.description,
      location: location ?? this.location,
      availability: availability ?? this.availability,
      ownerName: ownerName ?? this.ownerName,
      ownerEmail: ownerEmail ?? this.ownerEmail,
      ownerPhone: ownerPhone ?? this.ownerPhone,
      isFeatured: isFeatured ?? this.isFeatured,
      isCustom: isCustom,
    );
  }

  factory AssetItem.fromFirestore(String id, Map<String, dynamic> data) {
    final rawPrice = data['price'];
    final parsedPrice = rawPrice is num ? rawPrice.toDouble() : 48.0;
    final rawLrv = data['lrv'];
    final parsedLrv = rawLrv is num ? rawLrv.round().clamp(1, 99) : 50;
    final rawGallery = data['galleryImages'];
    final gallery = rawGallery is List
        ? rawGallery.whereType<String>().toList()
        : const <String>[];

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
      galleryImages: gallery,
      description: (data['description'] as String?)?.trim() ?? '',
      location: (data['location'] as String?)?.trim().isNotEmpty == true
          ? (data['location'] as String).trim()
          : 'Assetra Design Studio',
      availability: (data['availability'] as String?)?.trim().isNotEmpty == true
          ? (data['availability'] as String).trim()
          : 'Available',
      ownerName: (data['ownerName'] as String?)?.trim().isNotEmpty == true
          ? (data['ownerName'] as String).trim()
          : 'Assetra Studio',
      ownerEmail: (data['ownerEmail'] as String?)?.trim().isNotEmpty == true
          ? (data['ownerEmail'] as String).trim()
          : 'studio@assetra.app',
      ownerPhone: (data['ownerPhone'] as String?)?.trim().isNotEmpty == true
          ? (data['ownerPhone'] as String).trim()
          : '+91 98765 00100',
      isFeatured: data['isFeatured'] as bool? ?? false,
      isCustom: data['isCustom'] as bool? ?? false,
    );
  }

  factory AssetItem.fromPaintColor(
    PaintColor color, {
    required int index,
    String? ownerName,
    String? ownerEmail,
    String? ownerPhone,
  }) {
    final room = kRooms[index % kRooms.length];
    final basePrice = switch (color.finish) {
      'Gloss' => 64.0,
      'Satin' => 58.0,
      'Eggshell' => 52.0,
      _ => 46.0,
    };
    final price = basePrice + ((index % 4) * 4);
    const locations = [
      'Indiranagar Studio · Bengaluru',
      'Koregaon Atelier · Pune',
      'Banjara Showroom · Hyderabad',
      'Boat Club Gallery · Chennai',
      'Panampilly Hub · Kochi',
      'RS Puram Studio · Coimbatore',
    ];
    final availability = index % 5 == 4 ? 'Low Stock' : 'Available';

    return AssetItem(
      id: color.id,
      name: color.name,
      family: color.family,
      hex: color.hex,
      finish: color.finish,
      lrv: color.lrv,
      price: price,
      roomId: room.id,
      description:
          '${color.name} delivers a refined ${color.finish.toLowerCase()} finish '
          'with ${color.lrv}% light reflectance, crafted for ${room.name} interiors.',
      location: locations[index % locations.length],
      availability: availability,
      ownerName: color.isCustom && ownerName != null ? ownerName : 'Assetra Studio',
      ownerEmail:
          color.isCustom && ownerEmail != null ? ownerEmail : 'studio@assetra.app',
      ownerPhone:
          color.isCustom && ownerPhone != null ? ownerPhone : '+91 98765 00100',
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
        'galleryImages': galleryImages,
        'description': description,
        'location': location,
        'availability': availability,
        'ownerName': ownerName,
        'ownerEmail': ownerEmail,
        'ownerPhone': ownerPhone,
        'isFeatured': isFeatured,
        'isCustom': isCustom,
      };
}
