import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/asset_item.dart';
import '../models/paint_color.dart';
import '../services/asset_repository.dart';
import '../state/home_state.dart';
import '../theme/app_theme.dart';
import '../widgets/assetra_logo.dart';
import '../widgets/atelier_components.dart';
import '../widgets/color_swatch.dart';
import 'asset_details_screen.dart';

/// Interactive map displaying available studio assets and their locations.
class CommunityMapScreen extends StatefulWidget {
  const CommunityMapScreen({
    super.key,
    required this.state,
    required this.repository,
    required this.onOpenPreview,
  });

  final HomeState state;
  final AssetRepository repository;
  final VoidCallback onOpenPreview;

  @override
  State<CommunityMapScreen> createState() => _CommunityMapScreenState();
}

class _CommunityMapScreenState extends State<CommunityMapScreen> {
  final TransformationController _mapController = TransformationController();
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  bool _availableOnly = true;
  String? _selectedId;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() => _query = _searchController.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _mapController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  bool _isAvailable(AssetItem item) {
    final status = item.availability.toLowerCase();
    return status == 'available' || status == 'low stock';
  }

  List<AssetItem> _filterAssets(List<AssetItem> source) {
    return source.where((item) {
      if (_availableOnly && !_isAvailable(item)) return false;
      if (_query.isEmpty) return true;
      return item.name.toLowerCase().contains(_query) ||
          item.location.toLowerCase().contains(_query) ||
          item.family.toLowerCase().contains(_query);
    }).toList();
  }

  /// Resolves deterministic normalized `(x, y)` coordinates in `[0.12..0.88]`.
  Offset _markerPosition(AssetItem item, int index, int total) {
    final loc = item.location.toLowerCase();
    Offset anchor;
    if (loc.contains('indiranagar') || loc.contains('bengaluru')) {
      anchor = const Offset(0.46, 0.56);
    } else if (loc.contains('koramangala') || loc.contains('mg road')) {
      anchor = const Offset(0.56, 0.64);
    } else if (loc.contains('pune')) {
      anchor = const Offset(0.28, 0.34);
    } else if (loc.contains('hyderabad')) {
      anchor = const Offset(0.54, 0.36);
    } else if (loc.contains('chennai')) {
      anchor = const Offset(0.76, 0.58);
    } else if (loc.contains('kochi')) {
      anchor = const Offset(0.30, 0.78);
    } else if (loc.contains('coimbatore')) {
      anchor = const Offset(0.44, 0.72);
    } else {
      final hash = item.location.codeUnits.fold<int>(0, (a, b) => a * 31 + b);
      final angle = (hash % 360) * math.pi / 180;
      anchor = Offset(
        0.50 + 0.24 * math.cos(angle),
        0.50 + 0.22 * math.sin(angle),
      );
    }

    // Spread overlapping assets at the same studio into a tidy radial ring.
    final ringAngle = (index % 8) * (math.pi / 4);
    final radius = total > 1 ? 0.055 + (index ~/ 8) * 0.035 : 0.0;
    return Offset(
      (anchor.dx + math.cos(ringAngle) * radius).clamp(0.12, 0.88),
      (anchor.dy + math.sin(ringAngle) * radius).clamp(0.14, 0.84),
    );
  }

  void _zoomBy(double factor) {
    final current = _mapController.value.getMaxScaleOnAxis();
    final target = (current * factor).clamp(0.85, 2.4);
    final ratio = target / current;
    final updated = _mapController.value.clone();
    updated.scaleByDouble(ratio, ratio, ratio, 1.0);
    _mapController.value = updated;
  }

  void _resetZoom() {
    _mapController.value = Matrix4.identity();
  }

  void _openDetails(AssetItem item) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AssetDetailsScreen(
          item: item,
          state: widget.state,
          repository: widget.repository,
          onOpenPreview: widget.onOpenPreview,
        ),
      ),
    );
  }

  void _openPreview(AssetItem item) {
    widget.state.selectColor(item.toPaintColor());
    widget.state.selectRoom(item.resolveRoom());
    widget.onOpenPreview();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canPop = Navigator.of(context).canPop();

    return AnimatedBuilder(
      animation: Listenable.merge([widget.state, widget.repository]),
      builder: (context, _) {
        return Scaffold(
          key: const Key('community-map-screen'),
          appBar: AppBar(
            leadingWidth: 52,
            leading: canPop
                ? IconButton(
                    key: const Key('map-back'),
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                  )
                : const Padding(
                    padding: EdgeInsets.only(left: AppSpacing.md),
                    child: Center(child: AssetraLogo(size: 32)),
                  ),
            titleSpacing: canPop ? 4 : 10,
            title: const Text('Community Map'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: FilterChip(
                  key: const Key('map-available-filter'),
                  label: Text(
                    _availableOnly ? 'Available' : 'All Status',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _availableOnly
                          ? AppColors.ivoryCard
                          : AppColors.forestDeep,
                    ),
                  ),
                  selected: _availableOnly,
                  showCheckmark: false,
                  selectedColor: AppColors.forest,
                  backgroundColor: AppColors.ivoryCard,
                  side: BorderSide(
                    color:
                        _availableOnly ? AppColors.gold : AppColors.hairline,
                  ),
                  onSelected: (v) => setState(() => _availableOnly = v),
                ),
              ),
            ],
          ),
          body: StreamBuilder<List<AssetItem>>(
            stream: widget.repository.watchAssets(widget.state),
            initialData: widget.repository.buildFallbackAssets(widget.state),
            builder: (context, snapshot) {
              final allItems = snapshot.data ?? const <AssetItem>[];
              final items = _filterAssets(allItems);

              AssetItem? selectedItem;
              if (items.isNotEmpty) {
                selectedItem = items.firstWhere(
                  (item) => item.id == _selectedId,
                  orElse: () => items.first,
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      6,
                      AppSpacing.md,
                      10,
                    ),
                    child: TextField(
                      key: const Key('map-search'),
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Search city, studio location or shade',
                        prefixIcon: const Icon(Icons.location_searching_rounded),
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Clear map search',
                                onPressed: _searchController.clear,
                                icon: const Icon(
                                  Icons.close_rounded,
                                  size: 18,
                                ),
                              ),
                      ),
                    ),
                  ),

                  // Interactive Map Viewport
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(AppRadii.hero),
                          border: Border.all(
                            color: AppColors.goldBorder,
                            width: 1.4,
                          ),
                          boxShadow: AppShadows.hero,
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(
                            AppRadii.hero - 1,
                          ),
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final mapW = math.max(constraints.maxWidth, 360.0);
                              final mapH = math.max(
                                constraints.maxHeight,
                                280.0,
                              );

                              return Stack(
                                children: [
                                  InteractiveViewer(
                                    key: const Key('map-interactive-viewer'),
                                    transformationController: _mapController,
                                    minScale: 0.85,
                                    maxScale: 2.4,
                                    boundaryMargin: const EdgeInsets.all(40),
                                    child: SizedBox(
                                      width: mapW,
                                      height: mapH,
                                      child: Stack(
                                        children: [
                                          CustomPaint(
                                            size: Size(mapW, mapH),
                                            painter: _CommunityMapCanvasPainter(),
                                          ),
                                          for (var i = 0; i < items.length; i++)
                                            _buildPositionedMarker(
                                              item: items[i],
                                              position: _markerPosition(
                                                items[i],
                                                i,
                                                items.length,
                                              ),
                                              mapSize: Size(mapW, mapH),
                                              selected:
                                                  selectedItem?.id == items[i].id,
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),

                                  // Active marker count badge
                                  Positioned(
                                    top: 12,
                                    left: 12,
                                    child: AtelierPill(
                                      key: const Key('map-count-pill'),
                                      label:
                                          '${items.length} ${items.length == 1 ? 'location' : 'locations'}',
                                      icon: Icons.place_outlined,
                                      backgroundColor: AppColors.forestDeep
                                          .withValues(alpha: 0.90),
                                      foregroundColor: AppColors.ivoryCard,
                                      borderColor: AppColors.goldBright
                                          .withValues(alpha: 0.5),
                                    ),
                                  ),

                                  // Map Zoom Controls
                                  Positioned(
                                    top: 12,
                                    right: 12,
                                    child: Column(
                                      children: [
                                        _MapControlBtn(
                                          key: const Key('map-zoom-in'),
                                          tooltip: 'Zoom in',
                                          icon: Icons.add_rounded,
                                          onTap: () => _zoomBy(1.25),
                                        ),
                                        const SizedBox(height: 6),
                                        _MapControlBtn(
                                          key: const Key('map-zoom-out'),
                                          tooltip: 'Zoom out',
                                          icon: Icons.remove_rounded,
                                          onTap: () => _zoomBy(0.8),
                                        ),
                                        const SizedBox(height: 6),
                                        _MapControlBtn(
                                          key: const Key('map-zoom-reset'),
                                          tooltip: 'Reset map view',
                                          icon: Icons.my_location_rounded,
                                          onTap: _resetZoom,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),

                  if (items.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 36,
                      child: ListView.separated(
                        key: const Key('map-location-strip'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        scrollDirection: Axis.horizontal,
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          final isSelected = selectedItem?.id == item.id;
                          return ChoiceChip(
                            key: Key('map-chip-${item.id}'),
                            avatar: ColorDot(
                              color: PaintColor.colorFromHex(item.hex),
                              size: 16,
                            ),
                            label: Text(
                              item.location.split('·').last.trim(),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isSelected
                                    ? AppColors.ivoryCard
                                    : AppColors.forestDeep,
                              ),
                            ),
                            selected: isSelected,
                            showCheckmark: false,
                            selectedColor: AppColors.forest,
                            backgroundColor: AppColors.ivoryCard,
                            side: BorderSide(
                              color: isSelected
                                  ? AppColors.gold
                                  : AppColors.hairline,
                            ),
                            onSelected: (_) =>
                                setState(() => _selectedId = item.id),
                          );
                        },
                      ),
                    ),
                  ],

                  // Selected Asset Location Callout Card
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      10,
                      AppSpacing.md,
                      16,
                    ),
                    child: selectedItem == null
                        ? AtelierCard(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.location_off_outlined,
                                  color: AppColors.inkMuted,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'No matching studio assets found on the map.',
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : AtelierCard(
                            key: const Key('map-selected-card'),
                            padding: const EdgeInsets.all(14),
                            borderColor: AppColors.goldBorder,
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 220),
                              child: Column(
                                key: ValueKey<String>(selectedItem.id),
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      ColorDot(
                                        color:
                                            selectedItem.toPaintColor().color,
                                        size: 40,
                                        selected: true,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              selectedItem.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.titleMedium
                                                  ?.copyWith(
                                                color: AppColors.forestDeep,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Row(
                                              children: [
                                                const Icon(
                                                  Icons.location_on_outlined,
                                                  size: 14,
                                                  color: AppColors.forest,
                                                ),
                                                const SizedBox(width: 4),
                                                Expanded(
                                                  child: Text(
                                                    selectedItem.location,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: theme
                                                        .textTheme.bodySmall,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      AtelierPill(
                                        label: selectedItem.availability,
                                        backgroundColor:
                                            selectedItem.availability ==
                                                    'Available'
                                                ? AppColors.sageTint
                                                : AppColors.goldTint,
                                        foregroundColor: AppColors.forestDeep,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          key: const Key('map-view-details'),
                                          onPressed: () =>
                                              _openDetails(selectedItem!),
                                          icon: const Icon(
                                            Icons.info_outline_rounded,
                                            size: 17,
                                          ),
                                          label: const Text('View Details'),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: FilledButton.icon(
                                          key: const Key('map-preview-asset'),
                                          onPressed: () =>
                                              _openPreview(selectedItem!),
                                          icon: const Icon(
                                            Icons.visibility_outlined,
                                            size: 17,
                                            color: AppColors.goldBright,
                                          ),
                                          label: const Text('Preview'),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildPositionedMarker({
    required AssetItem item,
    required Offset position,
    required Size mapSize,
    required bool selected,
  }) {
    final left = position.dx * mapSize.width - 20;
    final top = position.dy * mapSize.height - 34;
    final color = PaintColor.colorFromHex(item.hex);

    return Positioned(
      left: left,
      top: top,
      child: GestureDetector(
        key: Key('map-marker-${item.id}'),
        onTap: () => setState(() => _selectedId = item.id),
        child: Tooltip(
          message: '${item.name} · ${item.location}',
          child: AnimatedScale(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutBack,
            scale: selected ? 1.22 : 1.0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.forestDeep : AppColors.ivoryCard,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected ? AppColors.goldBright : AppColors.forest,
                      width: selected ? 2.4 : 1.6,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (selected ? AppColors.gold : AppColors.forestDeep)
                            .withValues(alpha: selected ? 0.45 : 0.25),
                        blurRadius: selected ? 12 : 6,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.black.withValues(alpha: 0.12),
                        width: 0.8,
                      ),
                    ),
                  ),
                ),
                CustomPaint(
                  size: const Size(12, 8),
                  painter: _PinTipPainter(
                    selected ? AppColors.goldBright : AppColors.forest,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MapControlBtn extends StatelessWidget {
  const _MapControlBtn({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.ivoryCard.withValues(alpha: 0.94),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.hairline),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(icon, size: 19, color: AppColors.forestDeep),
          ),
        ),
      ),
    );
  }
}

class _PinTipPainter extends CustomPainter {
  const _PinTipPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _PinTipPainter old) => old.color != color;
}

/// Topographic botanical street map canvas in Warm Ivory, Sage and Gold.
class _CommunityMapCanvasPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Ivory parchment base
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFF4EFE3),
    );

    // Sage botanical parklands
    final parkPaint = Paint()..color = AppColors.sageTint;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.08, h * 0.14, w * 0.24, h * 0.20),
        const Radius.circular(24),
      ),
      parkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.62, h * 0.42, w * 0.26, h * 0.22),
        const Radius.circular(28),
      ),
      parkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.24, h * 0.64, w * 0.28, h * 0.20),
        const Radius.circular(22),
      ),
      parkPaint,
    );

    // Subtle river / contour band
    final river = Path()
      ..moveTo(0, h * 0.72)
      ..cubicTo(w * 0.28, h * 0.56, w * 0.65, h * 0.86, w, h * 0.68);
    canvas.drawPath(
      river,
      Paint()
        ..color = const Color(0xFFDCE7E3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 18
        ..strokeCap = StrokeCap.round,
    );

    // Secondary street grid
    final streetPaint = Paint()
      ..color = AppColors.ivoryCard
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    for (var i = 1; i <= 4; i++) {
      final y = h * i / 5;
      canvas.drawLine(Offset(0, y), Offset(w, y + h * 0.03), streetPaint);
    }
    for (var i = 1; i <= 4; i++) {
      final x = w * i / 5;
      canvas.drawLine(Offset(x, 0), Offset(x - w * 0.04, h), streetPaint);
    }

    // Major arterial boulevard in warm gold tint
    final boulevard = Path()
      ..moveTo(w * 0.10, h * 0.22)
      ..quadraticBezierTo(w * 0.48, h * 0.48, w * 0.88, h * 0.30);
    canvas.drawPath(
      boulevard,
      Paint()
        ..color = AppColors.gold.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round,
    );

    // Subtle district labels
    _drawDistrictLabel(canvas, 'WEST HUB', Offset(w * 0.16, h * 0.22));
    _drawDistrictLabel(canvas, 'CENTRAL STUDIO', Offset(w * 0.40, h * 0.48));
    _drawDistrictLabel(canvas, 'EAST SHOWROOM', Offset(w * 0.65, h * 0.22));
    _drawDistrictLabel(canvas, 'SOUTH GALLERY', Offset(w * 0.26, h * 0.84));
  }

  void _drawDistrictLabel(Canvas canvas, String text, Offset offset) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: AppColors.forestDeep.withValues(alpha: 0.38),
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.4,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _CommunityMapCanvasPainter old) => false;
}
