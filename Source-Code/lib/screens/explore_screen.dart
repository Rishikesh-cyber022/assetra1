import 'package:material_ui/material_ui.dart';

import '../data/paint_catalog.dart';
import '../models/paint_color.dart';
import '../state/home_state.dart';
import '../theme/app_theme.dart';
import '../widgets/assetra_logo.dart';
import '../widgets/atelier_components.dart';
import '../widgets/color_swatch.dart';
import '../widgets/custom_color_dialog.dart';

/// Browse the paint catalogue, filter by family and pick a colour to try.
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({
    super.key,
    required this.state,
    required this.onOpenPreview,
  });

  final HomeState state;
  final VoidCallback onOpenPreview;

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  String _family = 'All';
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

  List<PaintColor> get _visibleColors {
    return widget.state.allColors.where((color) {
      final familyMatch = _family == 'All' || color.family == _family;
      final queryMatch = _query.isEmpty ||
          color.name.toLowerCase().contains(_query) ||
          color.hex.toLowerCase().contains(_query) ||
          color.family.toLowerCase().contains(_query);
      return familyMatch && queryMatch;
    }).toList();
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
                hintText: 'Search shades, families or hex codes',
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
          SizedBox(
            height: 44,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              scrollDirection: Axis.horizontal,
              itemCount: families.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final family = families[index];
                final selected = family == activeFamily;
                return ChoiceChip(
                  label: Text(
                    family,
                    style: TextStyle(
                      color: selected
                          ? AppColors.ivoryCard
                          : AppColors.forestDeep,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  selected: selected,
                  showCheckmark: false,
                  selectedColor: AppColors.forest,
                  backgroundColor: AppColors.ivoryCard,
                  side: BorderSide(
                    color: selected ? AppColors.gold : AppColors.hairline,
                  ),
                  onSelected: (_) => setState(() => _family = family),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              12,
              AppSpacing.md,
              8,
            ),
            child: Row(
              children: [
                Text(
                  '${colors.length} ${colors.length == 1 ? 'curated shade' : 'curated shades'}',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.inkMuted,
                  ),
                ),
                const Spacer(),
                if (activeFamily != 'All')
                  AtelierPill(
                    label: activeFamily,
                    backgroundColor: AppColors.goldTint,
                    foregroundColor: AppColors.forestDeep,
                    borderColor: AppColors.goldBorder,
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
                              'No colours match "$_query"',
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
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _family = 'All');
                              },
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
