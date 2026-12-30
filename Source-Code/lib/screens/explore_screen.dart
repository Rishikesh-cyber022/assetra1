import 'package:material_ui/material_ui.dart';

import '../data/paint_catalog.dart';
import '../models/paint_color.dart';
import '../state/home_state.dart';
import '../theme/app_theme.dart';
import '../widgets/assetra_logo.dart';
import '../widgets/atelier_components.dart';
import '../widgets/color_swatch.dart';
import '../widgets/custom_color_dialog.dart';

class _CategoryMeta {
  const _CategoryMeta({
    required this.icon,
    required this.accent,
  });

  final IconData icon;
  final Color accent;
}

const Map<String, _CategoryMeta> _categoryMeta = {
  'All': _CategoryMeta(
    icon: Icons.apps_rounded,
    accent: AppColors.gold,
  ),
  'Neutrals': _CategoryMeta(
    icon: Icons.contrast_rounded,
    accent: Color(0xFFB6ACA0),
  ),
  'Warm': _CategoryMeta(
    icon: Icons.wb_sunny_outlined,
    accent: Color(0xFFC97B5D),
  ),
  'Cool': _CategoryMeta(
    icon: Icons.water_drop_outlined,
    accent: Color(0xFF5C7485),
  ),
  'Earthy': _CategoryMeta(
    icon: Icons.eco_outlined,
    accent: Color(0xFF7A6355),
  ),
  'Bold': _CategoryMeta(
    icon: Icons.auto_awesome_outlined,
    accent: AppColors.forest,
  ),
  'Custom': _CategoryMeta(
    icon: Icons.palette_outlined,
    accent: AppColors.goldDeep,
  ),
};

const List<String> _finishFilters = [
  'All Finishes',
  'Matte',
  'Eggshell',
  'Satin',
  'Gloss',
];

/// Browse asset categories, filter by finish or search, and preview shades.
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({
    super.key,
    required this.state,
    required this.onOpenPreview,
    this.onOpenAssets,
  });

  final HomeState state;
  final VoidCallback onOpenPreview;
  final VoidCallback? onOpenAssets;

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  String _family = 'All';
  String _finish = 'All Finishes';
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(
      () => setState(() => _query = _searchController.text.trim().toLowerCase()),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  int _countForFamily(String family) {
    if (family == 'All') return widget.state.allColors.length;
    return widget.state.allColors.where((c) => c.family == family).length;
  }

  List<PaintColor> get _visibleColors {
    return widget.state.allColors.where((color) {
      final familyMatch = _family == 'All' || color.family == _family;
      final finishMatch =
          _finish == 'All Finishes' || color.finish == _finish;
      final queryMatch = _query.isEmpty ||
          color.name.toLowerCase().contains(_query) ||
          color.hex.toLowerCase().contains(_query) ||
          color.family.toLowerCase().contains(_query) ||
          color.finish.toLowerCase().contains(_query);
      return familyMatch && finishMatch && queryMatch;
    }).toList();
  }

  bool get _hasActiveFilters =>
      _family != 'All' || _finish != 'All Finishes' || _query.isNotEmpty;

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _family = 'All';
      _finish = 'All Finishes';
    });
  }

  Future<void> _createCustomColor() async {
    final result = await showDialog<PaintColor>(
      context: context,
      builder: (_) => const CustomColorDialog(),
    );
    if (result == null || !mounted) return;
    widget.state.addCustomColor(
      name: result.name,
      hex: result.hex,
      finish: result.finish,
    );
    widget.onOpenPreview();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = _visibleColors;
    final families = [
      ...kColorFamilies,
      if (widget.state.customColors.isNotEmpty) 'Custom',
    ];
    final activeFamily = families.contains(_family) ? _family : 'All';

    return Scaffold(
      appBar: AppBar(
        leadingWidth: 52,
        leading: const Padding(
          padding: EdgeInsets.only(left: AppSpacing.md),
          child: Center(
            child: AssetraLogo(size: 32),
          ),
        ),
        titleSpacing: 10,
        title: const Text('Explore colours'),
        actions: [
          if (widget.onOpenAssets != null)
            IconButton.filledTonal(
              key: const Key('explore-open-assets'),
              tooltip: 'Asset listing',
              onPressed: widget.onOpenAssets,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.ivoryCard,
                foregroundColor: AppColors.forestDeep,
                side: const BorderSide(color: AppColors.hairline),
              ),
              icon: const Icon(Icons.view_list_rounded),
            ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton.filledTonal(
              tooltip: 'Create custom colour',
              onPressed: _createCustomColor,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.sageTint,
                foregroundColor: AppColors.forestDeep,
                side: const BorderSide(color: AppColors.goldBorder),
              ),
              icon: const Icon(Icons.add_rounded),
            ),
          ),
        ],
      ),
      body: Column(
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
              key: const Key('explore-search'),
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search shades, categories, finishes or hex',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: _searchController.clear,
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
              ),
            ),
          ),

          // Asset Categories header
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              8,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Asset Categories',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: AppColors.forestDeep,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${families.length} sets',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),

          // Horizontal Asset Category Cards
          SizedBox(
            height: 78,
            child: ListView.separated(
              key: const Key('explore-categories'),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              scrollDirection: Axis.horizontal,
              itemCount: families.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final family = families[index];
                final meta = _categoryMeta[family] ??
                    const _CategoryMeta(
                      icon: Icons.palette_outlined,
                      accent: AppColors.sage,
                    );
                return _CategoryCard(
                  key: Key('explore-category-${family.toLowerCase()}'),
                  label: family,
                  count: _countForFamily(family),
                  icon: meta.icon,
                  accent: meta.accent,
                  selected: family == activeFamily,
                  onTap: () => setState(() => _family = family),
                );
              },
            ),
          ),
          const SizedBox(height: 10),

          // Finish filters
          SizedBox(
            height: 36,
            child: ListView.separated(
              key: const Key('explore-finishes'),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              scrollDirection: Axis.horizontal,
              itemCount: _finishFilters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final finish = _finishFilters[index];
                final selected = finish == _finish;
                return ChoiceChip(
                  key: Key(
                    'explore-finish-${finish.toLowerCase().replaceAll(' ', '-')}',
                  ),
                  label: Text(
                    finish,
                    style: TextStyle(
                      color: selected
                          ? AppColors.forestDeep
                          : AppColors.inkMuted,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      fontSize: 12,
                    ),
                  ),
                  selected: selected,
                  showCheckmark: false,
                  selectedColor: AppColors.goldTint,
                  backgroundColor: AppColors.ivoryCard,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  side: BorderSide(
                    color: selected ? AppColors.gold : AppColors.hairline,
                  ),
                  onSelected: (_) => setState(() => _finish = finish),
                );
              },
            ),
          ),

          // Results count & reset action
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              10,
              AppSpacing.md,
              6,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${colors.length} ${colors.length == 1 ? 'shade available' : 'shades available'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: AppColors.inkMuted,
                    ),
                  ),
                ),
                if (_hasActiveFilters)
                  TextButton.icon(
                    key: const Key('explore-reset'),
                    onPressed: _resetFilters,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(Icons.refresh_rounded, size: 15),
                    label: const Text('Reset'),
                  ),
              ],
            ),
          ),

          Expanded(
            child: colors.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: AtelierCard(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: AppColors.sageTint,
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.goldBorder),
                              ),
                              child: const Icon(
                                Icons.palette_outlined,
                                size: 28,
                                color: AppColors.forestDeep,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              _query.isNotEmpty
                                  ? 'No colours match "$_query"'
                                  : 'No colours match these filters',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Try another colour name, hex value or reset your filters.',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall,
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton(
                              onPressed: _resetFilters,
                              child: const Text('Clear filters'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      4,
                      AppSpacing.md,
                      24,
                    ),
                    itemCount: colors.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 14,
                      childAspectRatio: 0.78,
                    ),
                    itemBuilder: (context, index) {
                      final color = colors[index];
                      return SmoothEntrance(
                        delayIndex: index < 8 ? index : 0,
                        child: ColorSwatchTile(
                          color: color,
                          selected: widget.state.selectedColor.id == color.id,
                          favourite: widget.state.isFavourite(color.id),
                          onTap: () {
                            widget.state.selectColor(color);
                            widget.onOpenPreview();
                          },
                          onFavourite: () =>
                              widget.state.toggleFavourite(color.id),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    super.key,
    required this.label,
    required this.count,
    required this.icon,
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final IconData icon;
  final Color accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      constraints: const BoxConstraints(minWidth: 94),
      decoration: BoxDecoration(
        gradient: selected
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.forestDeep, AppColors.forest],
              )
            : null,
        color: selected ? null : AppColors.ivoryCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: selected ? AppColors.gold : AppColors.hairline,
          width: selected ? 1.6 : 1,
        ),
        boxShadow: selected ? AppShadows.card : const [],
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: selected
                            ? Colors.white.withValues(alpha: 0.14)
                            : accent.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(
                        icon,
                        size: 16,
                        color: selected
                            ? AppColors.goldBright
                            : AppColors.forestDeep,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Text(
                      '$count',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? AppColors.goldBright
                            : AppColors.inkSubtle,
                      ),
                    ),
                  ],
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: selected
                        ? AppColors.ivoryCard
                        : AppColors.forestDeep,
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
