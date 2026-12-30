import 'package:material_ui/material_ui.dart';

import '../models/paint_color.dart';
import '../state/home_state.dart';
import '../theme/app_theme.dart';
import '../widgets/assetra_logo.dart';
import '../widgets/atelier_components.dart';
import '../widgets/color_swatch.dart';
import '../widgets/room_preview.dart';

/// Overview of the colours assigned to rooms, plus favourites and custom mixes.
class MyHomeScreen extends StatelessWidget {
  const MyHomeScreen({
    super.key,
    required this.state,
    required this.onOpenPreview,
    this.onSignOut,
  });

  final HomeState state;
  final VoidCallback onOpenPreview;
  final VoidCallback? onSignOut;

  void _previewColor(PaintColor color, {RoomKind? room}) {
    state.selectColor(color);
    if (room != null) state.selectRoom(room);
    onOpenPreview();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final favourites = state.favouriteColors;
    final progress = kRooms.isEmpty ? 0.0 : state.paintedRoomCount / kRooms.length;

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
        title: const Text('My Home'),
        actions: [
          if (state.isSignedIn)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: IconButton.filledTonal(
                tooltip: 'Sign out',
                onPressed: onSignOut ?? state.signOut,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.ivoryCard,
                  foregroundColor: AppColors.forestDeep,
                  side: const BorderSide(color: AppColors.hairline),
                ),
                icon: const Icon(Icons.logout_rounded, size: 19),
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.md, 6, AppSpacing.md, 24),
        children: [
          AtelierCard(
            padding: const EdgeInsets.all(18),
            borderColor: AppColors.goldBorder,
            shadows: AppShadows.hero,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.forestDeep, AppColors.forest],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.home_work_rounded,
                      size: 16,
                      color: AppColors.goldBright,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'HOME PALETTE',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.goldBright,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    if (state.isSignedIn)
                      AtelierPill(
                        label: state.isGuest
                            ? 'Guest'
                            : (state.userName ?? state.userEmail ?? 'Member'),
                        backgroundColor: Colors.white.withValues(alpha: 0.12),
                        foregroundColor: AppColors.ivoryCard,
                        borderColor: AppColors.goldBright.withValues(alpha: 0.4),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                IntrinsicHeight(
                  child: Row(
                    children: [
                      Expanded(
                        child: _HeroStat(
                          value: '${state.paintedRoomCount}/${kRooms.length}',
                          label: 'Rooms painted',
                        ),
                      ),
                      const VerticalDivider(
                        color: Color(0x44C69C43),
                        indent: 4,
                        endIndent: 4,
                      ),
                      Expanded(
                        child: _HeroStat(
                          value: '${favourites.length}',
                          label: 'Favourites',
                        ),
                      ),
                      const VerticalDivider(
                        color: Color(0x44C69C43),
                        indent: 4,
                        endIndent: 4,
                      ),
                      Expanded(
                        child: _HeroStat(
                          value: '${state.customColors.length}',
                          label: 'Custom mixes',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: progress),
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) {
                      return LinearProgressIndicator(
                        value: value,
                        minHeight: 6,
                        backgroundColor: Colors.white.withValues(alpha: 0.14),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.goldBright,
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Live Room Studio shortcut card
          AtelierCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RoomPreview(
                  room: state.room,
                  color: state.selectedColor,
                  lighting: state.lighting,
                  showTrim: state.showTrim,
                  height: 126,
                  compact: true,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    ColorDot(color: state.selectedColor.color, size: 32),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Active Visualiser · ${state.room.name}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontSize: 14.5,
                              color: AppColors.forestDeep,
                            ),
                          ),
                          Text(
                            '${state.selectedColor.name} · ${state.lighting.label}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonalIcon(
                      key: const Key('home-open-preview'),
                      onPressed: onOpenPreview,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.sageTint,
                        foregroundColor: AppColors.forestDeep,
                      ),
                      icon: const Icon(Icons.visibility_outlined, size: 17),
                      label: const Text('Preview'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          const AtelierSectionHeader(
            title: 'Rooms',
            subtitle: 'Tap a space to preview or adjust its wall shade',
          ),
          AtelierCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                for (var i = 0; i < kRooms.length; i++) ...[
                  if (i > 0)
                    const Divider(height: 1, indent: 16, endIndent: 16),
                  _RoomRow(
                    room: kRooms[i],
                    color: state.colorForRoom(kRooms[i].id),
                    onPreview: () {
                      final saved = state.colorForRoom(kRooms[i].id);
                      if (saved != null) {
                        _previewColor(saved, room: kRooms[i]);
                      } else {
                        state.selectRoom(kRooms[i]);
                        onOpenPreview();
                      }
                    },
                    onClear: state.colorForRoom(kRooms[i].id) == null
                        ? null
                        : () => state.clearRoom(kRooms[i].id),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 22),

          AtelierSectionHeader(
            title: 'Favourites',
            trailing: favourites.isEmpty
                ? null
                : AtelierPill(
                    label: '${favourites.length} saved',
                    backgroundColor: AppColors.goldTint,
                    foregroundColor: AppColors.goldDeep,
                    borderColor: AppColors.goldBorder,
                  ),
          ),
          if (favourites.isEmpty)
            AtelierCard(
              padding: const EdgeInsets.all(18),
              backgroundColor: AppColors.ivoryCard,
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: AppColors.sageTint,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.favorite_border_rounded,
                      color: AppColors.forest,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Tap the heart on any colour to keep it here.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            )
          else
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final color in favourites)
                  InputChip(
                    avatar: ColorDot(color: color.color, size: 22),
                    label: Text(
                      color.name,
                      style: const TextStyle(
                        color: AppColors.forestDeep,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    backgroundColor: AppColors.ivoryCard,
                    side: const BorderSide(color: AppColors.goldBorder),
                    deleteIconColor: AppColors.inkMuted,
                    onPressed: () => _previewColor(color),
                    onDeleted: () => state.toggleFavourite(color.id),
                  ),
              ],
            ),

          if (state.customColors.isNotEmpty) ...[
            const SizedBox(height: 22),
            AtelierSectionHeader(
              title: 'Custom mixes',
              trailing: AtelierPill(
                label: '${state.customColors.length}',
                backgroundColor: AppColors.sageTint,
                foregroundColor: AppColors.forest,
              ),
            ),
            AtelierCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  for (var i = 0; i < state.customColors.length; i++) ...[
                    if (i > 0)
                      const Divider(height: 1, indent: 16, endIndent: 16),
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      leading: ColorDot(
                        color: state.customColors[i].color,
                        size: 36,
                      ),
                      title: Text(
                        state.customColors[i].name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: AppColors.forestDeep,
                        ),
                      ),
                      subtitle: Text(
                        '${state.customColors[i].hex} · ${state.customColors[i].finish} · LRV ${state.customColors[i].lrv}%',
                        style: theme.textTheme.bodySmall,
                      ),
                      onTap: () => _previewColor(state.customColors[i]),
                      trailing: IconButton(
                        tooltip: 'Delete colour',
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.inkMuted,
                        ),
                        onPressed: () =>
                            state.deleteCustomColor(state.customColors[i].id),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          value,
          style: theme.textTheme.headlineSmall?.copyWith(
            color: AppColors.ivoryCard,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: AppColors.sageTint,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _RoomRow extends StatelessWidget {
  const _RoomRow({
    required this.room,
    required this.color,
    required this.onPreview,
    required this.onClear,
  });

  final RoomKind room;
  final PaintColor? color;
  final VoidCallback onPreview;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final paint = color;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      onTap: onPreview,
      leading: paint == null
          ? Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.sageTint,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.hairline, width: 1.2),
              ),
              child: Icon(
                room.icon,
                size: 17,
                color: AppColors.forest,
              ),
            )
          : ColorDot(color: paint.color, size: 36),
      title: Text(
        room.name,
        style: theme.textTheme.titleMedium?.copyWith(
          fontSize: 15.5,
          color: AppColors.forestDeep,
        ),
      ),
      subtitle: Text(
        paint == null ? 'Not painted yet' : '${paint.name} · ${paint.hex}',
        style: theme.textTheme.bodySmall,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Preview ${room.name}',
            onPressed: onPreview,
            icon: const Icon(
              Icons.visibility_outlined,
              color: AppColors.forest,
              size: 20,
            ),
          ),
          if (onClear != null)
            IconButton(
              tooltip: 'Clear room colour',
              onPressed: onClear,
              icon: const Icon(
                Icons.close_rounded,
                color: AppColors.inkMuted,
                size: 20,
              ),
            ),
        ],
      ),
    );
  }
}
