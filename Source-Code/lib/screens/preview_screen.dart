import 'package:material_ui/material_ui.dart';

import '../models/paint_color.dart';
import '../state/home_state.dart';
import '../theme/app_theme.dart';
import '../widgets/assetra_logo.dart';
import '../widgets/atelier_components.dart';
import '../widgets/color_swatch.dart';
import '../widgets/room_preview.dart';

/// Interactive wall colour preview for a chosen room and lighting condition.
class PreviewScreen extends StatelessWidget {
  const PreviewScreen({
    super.key,
    required this.state,
  });

  final HomeState state;

  void _showSavedMessage(BuildContext context, PaintColor color, RoomKind room) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: AppColors.goldBright,
                size: 18,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text('${color.name} saved to ${room.name}'),
              ),
            ],
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final theme = Theme.of(context);
        final color = state.selectedColor;
        final room = state.room;
        final saved = state.colorForRoom(room.id);
        final canCompare = saved != null && saved.hex != color.hex;
        final showCompare = state.compare && canCompare;
        final isFav = state.isFavourite(color.id);
        final canPop = Navigator.of(context).canPop();

        return Scaffold(
          appBar: AppBar(
            leadingWidth: 52,
            leading: canPop
                ? IconButton(
                    key: const Key('preview-back'),
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                  )
                : const Padding(
                    padding: EdgeInsets.only(left: AppSpacing.md),
                    child: Center(
                      child: AssetraLogo(size: 32),
                    ),
                  ),
            titleSpacing: canPop ? 4 : 10,
            title: const Text('Wall Preview'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: IconButton.filledTonal(
                  tooltip:
                      isFav ? 'Remove from favourites' : 'Add to favourites',
                  onPressed: () => state.toggleFavourite(color.id),
                  style: IconButton.styleFrom(
                    backgroundColor:
                        isFav ? AppColors.goldTint : AppColors.ivoryCard,
                    foregroundColor:
                        isFav ? AppColors.roseHeart : AppColors.forestDeep,
                    side: BorderSide(
                      color: isFav ? AppColors.goldBorder : AppColors.hairline,
                    ),
                  ),
                  icon: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    transitionBuilder: (child, anim) =>
                        ScaleTransition(scale: anim, child: child),
                    child: Icon(
                      isFav
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      key: ValueKey<bool>(isFav),
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: ListView(
            key: const Key('preview-scroll'),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              6,
              AppSpacing.md,
              24,
            ),
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                child: showCompare
                    ? _CompareView(
                        key: const ValueKey('compare-view'),
                        room: room,
                        saved: saved,
                        next: color,
                        lighting: state.lighting,
                        showTrim: state.showTrim,
                      )
                    : _PreviewCard(
                        key: const ValueKey('single-view'),
                        room: room,
                        color: color,
                        lighting: state.lighting,
                        showTrim: state.showTrim,
                      ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Colour specification card
              AtelierCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ColorDot(color: color.color, size: 46, selected: true),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                color.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  color: AppColors.forestDeep,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                color.family,
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        if (canCompare) ...[
                          const SizedBox(width: 8),
                          FilledButton.tonalIcon(
                            onPressed: state.toggleCompare,
                            style: FilledButton.styleFrom(
                              backgroundColor: showCompare
                                  ? AppColors.goldTint
                                  : AppColors.ivoryRecessed,
                              foregroundColor: AppColors.forestDeep,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppRadii.pill,
                                ),
                                side: BorderSide(
                                  color: showCompare
                                      ? AppColors.gold
                                      : AppColors.hairline,
                                ),
                              ),
                            ),
                            icon: const Icon(
                              Icons.compare_arrows_rounded,
                              size: 17,
                            ),
                            label: Text(showCompare ? 'Comparing' : 'Compare'),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        AtelierPill(
                          label: color.hex,
                          backgroundColor: AppColors.ivoryRecessed,
                          foregroundColor: AppColors.forestDeep,
                        ),
                        AtelierPill(
                          label: color.finish,
                          backgroundColor: AppColors.sageTint,
                          foregroundColor: AppColors.forest,
                        ),
                        AtelierPill(
                          label: 'LRV ${color.lrv}%',
                          backgroundColor: AppColors.goldTint,
                          foregroundColor: AppColors.goldDeep,
                          borderColor: AppColors.goldBorder,
                        ),
                      ],
                    ),
                    if (showCompare) ...[
                      const SizedBox(height: 10),
                      Text(
                        'Comparing your saved wall colour (${saved.name}) with ${color.name}.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Room picker
              const AtelierSectionHeader(title: 'Room'),
              SizedBox(
                height: 42,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: kRooms.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final candidate = kRooms[index];
                    final selected = candidate.id == room.id;
                    return ChoiceChip(
                      avatar: Icon(
                        candidate.icon,
                        size: 16,
                        color:
                            selected ? AppColors.goldBright : AppColors.forest,
                      ),
                      label: Text(
                        candidate.name,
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
                      onSelected: (_) => state.selectRoom(candidate),
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),

              // Lighting & trim controls
              const AtelierSectionHeader(title: 'Lighting'),
              AtelierCard(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: SegmentedButton<Lighting>(
                            segments: Lighting.values
                                .map(
                                  (mode) => ButtonSegment<Lighting>(
                                    value: mode,
                                    label: Text(mode.label),
                                    icon: Icon(mode.icon, size: 16),
                                  ),
                                )
                                .toList(),
                            selected: {state.lighting},
                            onSelectionChanged: (selection) {
                              if (selection.isNotEmpty) {
                                state.setLighting(selection.first);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Divider(height: 1),
                    SwitchListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 2,
                      ),
                      title: Text(
                        'Wall moulding',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontSize: 15,
                        ),
                      ),
                      subtitle: Text(
                        'Add decorative panel trim',
                        style: theme.textTheme.bodySmall,
                      ),
                      value: state.showTrim,
                      onChanged: (_) => state.toggleTrim(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Quick colour strip
              AtelierSectionHeader(
                title: 'Try a colour',
                trailing: AtelierPill(
                  label: '${state.allColors.length} shades',
                  backgroundColor: AppColors.sageTint,
                  foregroundColor: AppColors.forest,
                ),
              ),
              SizedBox(
                height: 68,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: state.allColors.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final candidate = state.allColors[index];
                    final isSelected = candidate.id == color.id;
                    return GestureDetector(
                      onTap: () => state.selectColor(candidate),
                      child: Column(
                        children: [
                          ColorDot(
                            color: candidate.color,
                            size: 40,
                            selected: isSelected,
                          ),
                          const SizedBox(height: 5),
                          SizedBox(
                            width: 52,
                            child: Text(
                              candidate.name,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: isSelected
                                    ? AppColors.forestDeep
                                    : AppColors.inkMuted,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 22),

              FilledButton.icon(
                key: const Key('save-room-color'),
                onPressed: () {
                  state.assignColorToRoom(room, color);
                  _showSavedMessage(context, color, room);
                },
                icon: const Icon(
                  Icons.check_rounded,
                  color: AppColors.goldBright,
                ),
                label: Text('Save ${color.name} to ${room.name}'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.input),
                    side: const BorderSide(color: AppColors.goldBorder),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({
    super.key,
    required this.room,
    required this.color,
    required this.lighting,
    required this.showTrim,
  });

  final RoomKind room;
  final PaintColor color;
  final Lighting lighting;
  final bool showTrim;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        RoomPreview(
          room: room,
          color: color,
          lighting: lighting,
          showTrim: showTrim,
          height: 244,
        ),
        Positioned(
          top: 12,
          left: 12,
          child: _Badge(label: room.name, icon: room.icon),
        ),
        Positioned(
          top: 12,
          right: 12,
          child: _Badge(label: lighting.label, icon: lighting.icon),
        ),
      ],
    );
  }
}

class _CompareView extends StatelessWidget {
  const _CompareView({
    super.key,
    required this.room,
    required this.saved,
    required this.next,
    required this.lighting,
    required this.showTrim,
  });

  final RoomKind room;
  final PaintColor saved;
  final PaintColor next;
  final Lighting lighting;
  final bool showTrim;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 6, left: 2),
                child: AtelierPill(
                  label: 'Saved · ${saved.name}',
                  backgroundColor: AppColors.sageTint,
                  foregroundColor: AppColors.forestDeep,
                ),
              ),
              RoomPreview(
                room: room,
                color: saved,
                lighting: lighting,
                showTrim: showTrim,
                height: 210,
                compact: true,
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 6, left: 2),
                child: AtelierPill(
                  label: 'New · ${next.name}',
                  backgroundColor: AppColors.goldTint,
                  foregroundColor: AppColors.forestDeep,
                  borderColor: AppColors.goldBorder,
                ),
              ),
              RoomPreview(
                room: room,
                color: next,
                lighting: lighting,
                showTrim: showTrim,
                height: 210,
                compact: true,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, this.icon});

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.forestDeep.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: AppColors.goldBright.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: AppColors.goldBright),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: const TextStyle(
              color: AppColors.ivoryCard,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
