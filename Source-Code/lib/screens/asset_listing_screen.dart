import 'package:material_ui/material_ui.dart';

import '../data/paint_catalog.dart';
import '../models/asset_item.dart';
import '../models/paint_color.dart';
import '../services/asset_repository.dart';
import '../state/home_state.dart';
import '../theme/app_theme.dart';
import '../widgets/assetra_logo.dart';
import '../widgets/atelier_components.dart';
import '../widgets/color_swatch.dart';
import '../widgets/room_preview.dart';
import 'asset_details_screen.dart';
import 'asset_form_screen.dart';
import 'community_map_screen.dart';

/// Modern Firebase-connected Asset Listing page with images, search, filters and sorting.
class AssetListingScreen extends StatefulWidget {
  const AssetListingScreen({
    super.key,
    required this.state,
    required this.repository,
    required this.onOpenPreview,
  });

  final HomeState state;
  final AssetRepository repository;
  final VoidCallback onOpenPreview;

  @override
  State<AssetListingScreen> createState() => _AssetListingScreenState();
}

class _AssetListingScreenState extends State<AssetListingScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  String _category = 'All';
  String _finish = 'All';
  AssetSortOption _sort = AssetSortOption.featured;

  static const _finishes = ['All', 'Matte', 'Eggshell', 'Satin', 'Gloss'];

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() => _query = _searchController.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<AssetItem> _applyFiltersAndSort(List<AssetItem> source) {
    final filtered = source.where((item) {
      final categoryMatch = switch (_category) {
        'All' => true,
        'Featured' => item.isFeatured,
        _ => item.family == _category,
      };
      final finishMatch = _finish == 'All' || item.finish == _finish;
      final roomName = item.resolveRoom().name.toLowerCase();
      final queryMatch = _query.isEmpty ||
          item.name.toLowerCase().contains(_query) ||
          item.family.toLowerCase().contains(_query) ||
          item.finish.toLowerCase().contains(_query) ||
          item.hex.toLowerCase().contains(_query) ||
          roomName.contains(_query);
      return categoryMatch && finishMatch && queryMatch;
    }).toList();

    switch (_sort) {
      case AssetSortOption.featured:
        filtered.sort((a, b) {
          final f = (b.isFeatured ? 1 : 0).compareTo(a.isFeatured ? 1 : 0);
          return f != 0 ? f : a.name.compareTo(b.name);
        });
        break;
      case AssetSortOption.nameAsc:
        filtered.sort((a, b) => a.name.compareTo(b.name));
        break;
      case AssetSortOption.lrvDesc:
        filtered.sort((a, b) => b.lrv.compareTo(a.lrv));
        break;
      case AssetSortOption.priceAsc:
        filtered.sort((a, b) => a.price.compareTo(b.price));
        break;
    }
    return filtered;
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _category = 'All';
      _finish = 'All';
      _sort = AssetSortOption.featured;
    });
  }

  void _openAssetPreview(AssetItem item) {
    widget.state.selectColor(item.toPaintColor());
    widget.state.selectRoom(item.resolveRoom());
    widget.onOpenPreview();
  }

  void _openAddAsset() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AssetFormScreen(
          state: widget.state,
          repository: widget.repository,
        ),
      ),
    );
  }

  void _openCommunityMap() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CommunityMapScreen(
          state: widget.state,
          repository: widget.repository,
          onOpenPreview: widget.onOpenPreview,
        ),
      ),
    );
  }

  void _openAssetDetails(AssetItem item) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 260),
        reverseTransitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (_, _, _) => AssetDetailsScreen(
          item: item,
          state: widget.state,
          repository: widget.repository,
          onOpenPreview: widget.onOpenPreview,
        ),
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.04, 0),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canPop = Navigator.of(context).canPop();
    final isLive = widget.repository.isFirestoreConnected;
    final categories = [
      'All',
      'Featured',
      ...kColorFamilies.where((f) => f != 'All'),
      if (widget.state.customColors.isNotEmpty) 'Custom',
    ];

    return AnimatedBuilder(
      animation: Listenable.merge([widget.state, widget.repository]),
      builder: (context, _) {
        return Scaffold(
          key: const Key('asset-listing-screen'),
          appBar: AppBar(
            leadingWidth: 52,
            leading: canPop
                ? IconButton(
                    key: const Key('assets-back'),
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                  )
                : const Padding(
                    padding: EdgeInsets.only(left: AppSpacing.md),
                    child: Center(child: AssetraLogo(size: 32)),
                  ),
            titleSpacing: canPop ? 4 : 10,
            title: const Text('Asset Listing'),
            actions: [
              IconButton.filledTonal(
                key: const Key('assets-open-map'),
                tooltip: 'View on map',
                onPressed: _openCommunityMap,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.ivoryCard,
                  foregroundColor: AppColors.forestDeep,
                  side: const BorderSide(color: AppColors.hairline),
                ),
                icon: const Icon(Icons.map_outlined, size: 20),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: AtelierPill(
                  key: const Key('assets-sync-badge'),
                  label: isLive ? 'Firebase Live' : 'Studio Cache',
                  icon: isLive
                      ? Icons.cloud_done_outlined
                      : Icons.layers_outlined,
                  backgroundColor:
                      isLive ? AppColors.sageTint : AppColors.goldTint,
                  foregroundColor: AppColors.forestDeep,
                  borderColor: AppColors.goldBorder,
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            key: const Key('assets-add-fab'),
            onPressed: _openAddAsset,
            backgroundColor: AppColors.forest,
            foregroundColor: AppColors.ivoryCard,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: AppColors.goldBorder),
            ),
            icon: const Icon(Icons.add_rounded, color: AppColors.goldBright),
            label: const Text('Add Asset'),
          ),
          body: StreamBuilder<List<AssetItem>>(
            stream: widget.repository.watchAssets(widget.state),
            initialData: widget.repository.buildFallbackAssets(widget.state),
            builder: (context, snapshot) {
              final allItems = snapshot.data ?? const <AssetItem>[];
              final items = _applyFiltersAndSort(allItems);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      6,
                      AppSpacing.md,
                      12,
                    ),
                    child: TextField(
                      key: const Key('assets-search'),
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Search assets, rooms, finishes or hex',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Clear asset search',
                                onPressed: _searchController.clear,
                                icon: const Icon(
                                  Icons.close_rounded,
                                  size: 18,
                                ),
                              ),
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 40,
                    child: ListView.separated(
                      key: const Key('assets-categories'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                      ),
                      scrollDirection: Axis.horizontal,
                      itemCount: categories.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final cat = categories[index];
                        final selected = cat == _category;
                        return ChoiceChip(
                          key: Key('assets-category-${cat.toLowerCase()}'),
                          label: Text(
                            cat,
                            style: TextStyle(
                              color: selected
                                  ? AppColors.ivoryCard
                                  : AppColors.forestDeep,
                              fontWeight: FontWeight.w600,
                              fontSize: 12.5,
                            ),
                          ),
                          selected: selected,
                          showCheckmark: false,
                          selectedColor: AppColors.forest,
                          backgroundColor: AppColors.ivoryCard,
                          side: BorderSide(
                            color: selected
                                ? AppColors.gold
                                : AppColors.hairline,
                          ),
                          onSelected: (_) => setState(() => _category = cat),
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      10,
                      AppSpacing.md,
                      8,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${items.length} ${items.length == 1 ? 'asset' : 'assets'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: AppColors.inkMuted,
                            ),
                          ),
                        ),
                        PopupMenuButton<String>(
                          key: const Key('assets-finish-button'),
                          color: AppColors.ivoryCard,
                          onSelected: (value) =>
                              setState(() => _finish = value),
                          itemBuilder: (_) => _finishes
                              .map(
                                (f) => PopupMenuItem<String>(
                                  value: f,
                                  child: Text(f == 'All' ? 'All Finishes' : f),
                                ),
                              )
                              .toList(),
                          child: AtelierPill(
                            label: _finish == 'All' ? 'Finish' : _finish,
                            icon: Icons.filter_list_rounded,
                            backgroundColor: _finish == 'All'
                                ? AppColors.ivoryCard
                                : AppColors.goldTint,
                            foregroundColor: AppColors.forestDeep,
                            borderColor: _finish == 'All'
                                ? AppColors.hairline
                                : AppColors.gold,
                          ),
                        ),
                        const SizedBox(width: 8),
                        PopupMenuButton<AssetSortOption>(
                          key: const Key('assets-sort-button'),
                          color: AppColors.ivoryCard,
                          onSelected: (option) =>
                              setState(() => _sort = option),
                          itemBuilder: (_) => AssetSortOption.values
                              .map(
                                (option) => PopupMenuItem<AssetSortOption>(
                                  value: option,
                                  child: Text(option.label),
                                ),
                              )
                              .toList(),
                          child: AtelierPill(
                            label: _sort.label,
                            icon: Icons.swap_vert_rounded,
                            backgroundColor: AppColors.sageTint,
                            foregroundColor: AppColors.forestDeep,
                            borderColor: AppColors.goldBorder,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: items.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              child: AtelierCard(
                                padding: const EdgeInsets.all(AppSpacing.lg),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.inventory_2_outlined,
                                      size: 42,
                                      color: AppColors.forest,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'No assets match these filters',
                                      style: theme.textTheme.titleMedium,
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 10),
                                    OutlinedButton(
                                      onPressed: _resetFilters,
                                      child: const Text('Reset filters'),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                        : ListView.separated(
                            key: const Key('assets-list'),
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.md,
                              4,
                              AppSpacing.md,
                              24,
                            ),
                            itemCount: items.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 14),
                            itemBuilder: (context, index) {
                              final item = items[index];
                              return _AssetListingCard(
                                item: item,
                                favourite: widget.state.isFavourite(item.id),
                                onTap: () => _openAssetDetails(item),
                                onFavourite: () =>
                                    widget.state.toggleFavourite(item.id),
                                onPreview: () => _openAssetPreview(item),
                              );
                            },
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
}

class _AssetListingCard extends StatelessWidget {
  const _AssetListingCard({
    required this.item,
    required this.favourite,
    required this.onTap,
    required this.onFavourite,
    required this.onPreview,
  });

  final AssetItem item;
  final bool favourite;
  final VoidCallback onTap;
  final VoidCallback onFavourite;
  final VoidCallback onPreview;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final paintColor = item.toPaintColor();
    final room = item.resolveRoom();
    final hasImageUrl =
        item.imageUrl != null && item.imageUrl!.trim().isNotEmpty;

    return AtelierCard(
      key: Key('asset-card-${item.id}'),
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.card),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadii.card - 1),
            ),
            child: SizedBox(
              height: 152,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (hasImageUrl)
                    Image.network(
                      item.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _AssetRoomVisual(
                        room: room,
                        color: paintColor,
                      ),
                    )
                  else
                    _AssetRoomVisual(
                      room: room,
                      color: paintColor,
                    ),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.forestDeep.withValues(alpha: 0.84),
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                        border: Border.all(
                          color: AppColors.goldBright.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Text(
                        item.isFeatured ? 'Featured · ${item.family}' : item.family,
                        style: const TextStyle(
                          color: AppColors.ivoryCard,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Material(
                      color: AppColors.ivoryCard.withValues(alpha: 0.92),
                      shape: const CircleBorder(
                        side: BorderSide(color: AppColors.hairline),
                      ),
                      child: InkWell(
                        key: Key('asset-fav-${item.id}'),
                        customBorder: const CircleBorder(),
                        onTap: onFavourite,
                        child: SizedBox(
                          width: 34,
                          height: 34,
                          child: Icon(
                            favourite
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            size: 17,
                            color: favourite
                                ? AppColors.roseHeart
                                : AppColors.inkMuted,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ColorDot(color: paintColor.color, size: 34),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: AppColors.forestDeep,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Paired for ${room.name}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    AtelierPill(
                      label: '\$${item.price.toStringAsFixed(0)}',
                      backgroundColor: AppColors.goldTint,
                      foregroundColor: AppColors.forestDeep,
                      borderColor: AppColors.goldBorder,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          AtelierPill(
                            label: item.hex,
                            backgroundColor: AppColors.ivoryRecessed,
                            foregroundColor: AppColors.forestDeep,
                          ),
                          AtelierPill(
                            label: item.finish,
                            backgroundColor: AppColors.sageTint,
                            foregroundColor: AppColors.forest,
                          ),
                          AtelierPill(
                            label: 'LRV ${item.lrv}%',
                            backgroundColor: AppColors.ivoryRecessed,
                            foregroundColor: AppColors.inkMuted,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonalIcon(
                      key: Key('asset-preview-${item.id}'),
                      onPressed: onPreview,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.forest,
                        foregroundColor: AppColors.ivoryCard,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      icon: const Icon(
                        Icons.visibility_outlined,
                        size: 16,
                        color: AppColors.goldBright,
                      ),
                      label: const Text('Preview'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
        ),
      ),
    );
  }
}

class _AssetRoomVisual extends StatelessWidget {
  const _AssetRoomVisual({
    required this.room,
    required this.color,
  });

  final RoomKind room;
  final PaintColor color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: RoomPainter(
        room: room,
        wallColor: color,
        lighting: Lighting.day,
        showTrim: true,
        compact: true,
      ),
    );
  }
}
