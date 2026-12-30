import 'package:material_ui/material_ui.dart';

import '../models/paint_color.dart';
import '../services/activity_repository.dart';
import '../services/learning_repository.dart';
import '../services/notifications_repository.dart';
import '../state/home_state.dart';
import '../theme/app_theme.dart';
import '../widgets/assetra_logo.dart';
import '../widgets/atelier_components.dart';
import '../widgets/color_swatch.dart';
import '../widgets/room_preview.dart';
import 'activity_tracker_screen.dart';
import 'notifications_screen.dart';

/// Modern Home Dashboard displaying greeting, profile, notifications, search,
/// asset statistics, recent activities, rooms, favourites and custom mixes.
class MyHomeScreen extends StatefulWidget {
  const MyHomeScreen({
    super.key,
    required this.state,
    required this.onOpenPreview,
    this.activityRepository,
    this.learningRepository,
    this.notificationsRepository,
    this.onOpenAssets,
    this.onOpenProfile,
    this.onSignOut,
  });

  final HomeState state;
  final VoidCallback onOpenPreview;
  final ActivityRepository? activityRepository;
  final LearningRepository? learningRepository;
  final NotificationsRepository? notificationsRepository;
  final VoidCallback? onOpenAssets;
  final VoidCallback? onOpenProfile;
  final VoidCallback? onSignOut;

  @override
  State<MyHomeScreen> createState() => _MyHomeScreenState();
}

class _MyHomeScreenState extends State<MyHomeScreen> {
  final _searchController = TextEditingController();
  String _query = '';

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

  void _previewColor(PaintColor color, {RoomKind? room}) {
    widget.state.selectColor(color);
    if (room != null) widget.state.selectRoom(room);
    widget.onOpenPreview();
  }

  void _openActivityTracker() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ActivityTrackerScreen(
          state: widget.state,
          repository: widget.activityRepository ?? ActivityRepository(),
          learningRepository: widget.learningRepository,
        ),
      ),
    );
  }

  void _openNotificationsPage() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NotificationsScreen(
          state: widget.state,
          repository:
              widget.notificationsRepository ?? NotificationsRepository(),
        ),
      ),
    );
  }

  String _greetingName() {
    final state = widget.state;
    if (state.isGuest) return 'Guest';
    if (state.userName != null && state.userName!.trim().isNotEmpty) {
      return state.userName!.trim().split(RegExp(r'\s+')).first;
    }
    if (state.userEmail != null && state.userEmail!.contains('@')) {
      return state.userEmail!.split('@').first;
    }
    return 'Designer';
  }

  String _avatarInitial() {
    final name = _greetingName();
    return name.isEmpty ? 'A' : name.characters.first.toUpperCase();
  }

  String _formatRelativeTime(int timestampMs) {
    if (timestampMs <= 0) return 'Recently';
    final diff = DateTime.now().millisecondsSinceEpoch - timestampMs;
    if (diff < 60 * 1000) return 'Just now';
    final mins = diff ~/ (60 * 1000);
    if (mins < 60) return '${mins}m ago';
    final hours = mins ~/ 60;
    if (hours < 24) return '${hours}h ago';
    final days = hours ~/ 24;
    return '${days}d ago';
  }

  Future<void> _openNotifications() async {
    widget.state.markNotificationsRead();
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.ivoryCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        final items = widget.state.activities;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.notifications_active_outlined,
                      color: AppColors.forestDeep,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Studio Notifications',
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: AppColors.forestDeep,
                        ),
                      ),
                    ),
                    AtelierPill(
                      label: items.isEmpty ? 'All clear' : '${items.length}',
                      backgroundColor: AppColors.sageTint,
                      foregroundColor: AppColors.forestDeep,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (items.isEmpty)
                  AtelierCard(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'Welcome to Assetra Studio! Paint a room or save a favourite shade to see live updates here.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 240),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: items.take(6).length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, index) {
                        final item = items[index];
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 2,
                          ),
                          leading: item.hex != null
                              ? ColorDot(
                                  color: PaintColor.colorFromHex(item.hex!),
                                  size: 30,
                                )
                              : const CircleAvatar(
                                  radius: 15,
                                  backgroundColor: AppColors.sageTint,
                                  child: Icon(
                                    Icons.auto_awesome_rounded,
                                    size: 16,
                                    color: AppColors.forestDeep,
                                  ),
                                ),
                          title: Text(
                            item.title,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            '${item.category} · ${_formatRelativeTime(item.timestampMs)}',
                            style: theme.textTheme.bodySmall,
                          ),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  key: const Key('sheet-open-notifications'),
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    _openNotificationsPage();
                  },
                  icon: const Icon(
                    Icons.notifications_active_outlined,
                    color: AppColors.goldBright,
                    size: 18,
                  ),
                  label: const Text('View All Notifications'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = widget.state;
    final favourites = state.favouriteColors;
    final progress = kRooms.isEmpty ? 0.0 : state.paintedRoomCount / kRooms.length;
    final avgLrv = state.averagePaintedLrv;
    final unread = state.unreadNotifications;

    final filteredRooms = kRooms.where((room) {
      if (_query.isEmpty) return true;
      final saved = state.colorForRoom(room.id);
      return room.name.toLowerCase().contains(_query) ||
          (saved != null &&
              (saved.name.toLowerCase().contains(_query) ||
                  saved.hex.toLowerCase().contains(_query)));
    }).toList();

    final filteredFavs = favourites.where((color) {
      if (_query.isEmpty) return true;
      return color.name.toLowerCase().contains(_query) ||
          color.hex.toLowerCase().contains(_query);
    }).toList();

    final filteredCustom = state.customColors.where((color) {
      if (_query.isEmpty) return true;
      return color.name.toLowerCase().contains(_query) ||
          color.hex.toLowerCase().contains(_query) ||
          color.finish.toLowerCase().contains(_query);
    }).toList();

    final filteredActivities = state.activities.where((item) {
      if (_query.isEmpty) return true;
      return item.title.toLowerCase().contains(_query) ||
          item.category.toLowerCase().contains(_query);
    }).toList();

    return Scaffold(
      key: const Key('home-dashboard'),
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
          IconButton.filledTonal(
            key: const Key('home-notifications'),
            tooltip: 'Notifications',
            onPressed: _openNotifications,
            style: IconButton.styleFrom(
              backgroundColor: AppColors.ivoryCard,
              foregroundColor: AppColors.forestDeep,
              side: const BorderSide(color: AppColors.hairline),
            ),
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.notifications_none_rounded, size: 21),
                if (unread > 0)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      key: const Key('home-unread-dot'),
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: AppColors.gold,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.ivoryCard,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: InkWell(
              key: const Key('home-profile-icon'),
              borderRadius: BorderRadius.circular(AppRadii.pill),
              onTap: widget.onOpenProfile ?? widget.onSignOut,
              child: Tooltip(
                message: 'Profile',
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.forest, AppColors.forestDeep],
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.goldBright,
                      width: 1.4,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      _avatarInitial(),
                      style: const TextStyle(
                        color: AppColors.ivoryCard,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        key: const Key('home-scroll'),
        padding: const EdgeInsets.fromLTRB(AppSpacing.md, 4, AppSpacing.md, 24),
        children: [
          // Welcome message card
          SmoothEntrance(
            delayIndex: 0,
            child: AtelierCard(
              padding: const EdgeInsets.all(16),
              backgroundColor: AppColors.sageTint.withValues(alpha: 0.55),
              borderColor: AppColors.sageMuted.withValues(alpha: 0.5),
              shadows: const [],
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'WELCOME BACK',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppColors.forest,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Hello, ${_greetingName()}',
                          key: const Key('home-welcome-title'),
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: AppColors.forestDeep,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          state.userEmail != null && !state.isGuest
                              ? '${state.userEmail!} · Curated wall & asset studio'
                              : 'Track rooms, studio shades and lighting previews',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.ivoryCard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.goldBorder),
                    ),
                    child: const Icon(
                      Icons.auto_awesome_rounded,
                      color: AppColors.goldDeep,
                      size: 22,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Search bar
          TextField(
            key: const Key('home-search'),
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search rooms, shades or activities',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear dashboard search',
                      onPressed: _searchController.clear,
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
            ),
          ),
          const SizedBox(height: 18),

          // Asset Statistics Section
          AtelierSectionHeader(
            title: 'Asset Statistics',
            subtitle: 'Live summary of your rooms, mixes and shade library',
            trailing: widget.onOpenAssets == null
                ? null
                : TextButton.icon(
                    key: const Key('home-view-assets'),
                    onPressed: widget.onOpenAssets,
                    icon: const Icon(Icons.grid_view_rounded, size: 16),
                    label: const Text('View All'),
                  ),
          ),
          SmoothEntrance(
            delayIndex: 1,
            child: Column(
              children: [
                AtelierCard(
                  key: const Key('home-asset-hero'),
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
                                  : (state.userName ??
                                      state.userEmail ??
                                      'Member'),
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.12),
                              foregroundColor: AppColors.ivoryCard,
                              borderColor:
                                  AppColors.goldBright.withValues(alpha: 0.4),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      IntrinsicHeight(
                        child: Row(
                          children: [
                            Expanded(
                              child: _HeroStat(
                                value:
                                    '${state.paintedRoomCount}/${kRooms.length}',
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
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.14),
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
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _MiniStatCard(
                        icon: Icons.wb_sunny_outlined,
                        label: 'Avg. Room LRV',
                        value: avgLrv == null ? '—' : '$avgLrv%',
                        caption: avgLrv == null
                            ? 'Paint a room first'
                            : 'Light reflectance',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _MiniStatCard(
                        icon: Icons.palette_outlined,
                        label: 'Shade Library',
                        value: '${state.allColors.length}',
                        caption: '${kRooms.length} room presets',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Live Room Studio shortcut card
          if (_query.isEmpty) ...[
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
                        onPressed: widget.onOpenPreview,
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
          ],

          // Recent Activities Section
          AtelierSectionHeader(
            title: 'Recent Activities',
            trailing: InkWell(
              key: const Key('home-open-activity-tracker'),
              onTap: _openActivityTracker,
              borderRadius: BorderRadius.circular(AppRadii.pill),
              child: const AtelierPill(
                label: 'Tracker',
                icon: Icons.insights_rounded,
                backgroundColor: AppColors.goldTint,
                foregroundColor: AppColors.forestDeep,
                borderColor: AppColors.goldBorder,
              ),
            ),
          ),
          if (filteredActivities.isEmpty)
            AtelierCard(
              key: const Key('home-activities-empty'),
              padding: const EdgeInsets.all(16),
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
                      Icons.history_rounded,
                      color: AppColors.forest,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _query.isEmpty
                          ? 'Recent room updates, custom mixes and favourites will appear here.'
                          : 'No activities match "$_query".',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            )
          else
            AtelierCard(
              key: const Key('home-activities-card'),
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  for (var i = 0;
                      i < filteredActivities.take(5).length;
                      i++) ...[
                    if (i > 0)
                      const Divider(height: 1, indent: 16, endIndent: 16),
                    _ActivityRow(
                      item: filteredActivities[i],
                      timeAgo: _formatRelativeTime(
                        filteredActivities[i].timestampMs,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 22),

          // Rooms Section
          const AtelierSectionHeader(
            title: 'Rooms',
            subtitle: 'Tap a space to preview or adjust its wall shade',
          ),
          if (filteredRooms.isEmpty)
            AtelierCard(
              padding: const EdgeInsets.all(16),
              child: Text(
                'No rooms match "$_query".',
                style: theme.textTheme.bodyMedium,
              ),
            )
          else
            AtelierCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  for (var i = 0; i < filteredRooms.length; i++) ...[
                    if (i > 0)
                      const Divider(height: 1, indent: 16, endIndent: 16),
                    _RoomRow(
                      room: filteredRooms[i],
                      color: state.colorForRoom(filteredRooms[i].id),
                      onPreview: () {
                        final saved = state.colorForRoom(filteredRooms[i].id);
                        if (saved != null) {
                          _previewColor(saved, room: filteredRooms[i]);
                        } else {
                          state.selectRoom(filteredRooms[i]);
                          widget.onOpenPreview();
                        }
                      },
                      onClear: state.colorForRoom(filteredRooms[i].id) == null
                          ? null
                          : () => state.clearRoom(filteredRooms[i].id),
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 22),

          // Favourites Section
          AtelierSectionHeader(
            title: 'Favourites',
            trailing: filteredFavs.isEmpty
                ? null
                : AtelierPill(
                    label: '${filteredFavs.length} saved',
                    backgroundColor: AppColors.goldTint,
                    foregroundColor: AppColors.goldDeep,
                    borderColor: AppColors.goldBorder,
                  ),
          ),
          if (filteredFavs.isEmpty)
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
                      _query.isEmpty
                          ? 'Tap the heart on any colour to keep it here.'
                          : 'No favourite colours match "$_query".',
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
                for (final color in filteredFavs)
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

          if (filteredCustom.isNotEmpty) ...[
            const SizedBox(height: 22),
            AtelierSectionHeader(
              title: 'Custom mixes',
              trailing: AtelierPill(
                label: '${filteredCustom.length}',
                backgroundColor: AppColors.sageTint,
                foregroundColor: AppColors.forest,
              ),
            ),
            AtelierCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  for (var i = 0; i < filteredCustom.length; i++) ...[
                    if (i > 0)
                      const Divider(height: 1, indent: 16, endIndent: 16),
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      leading: ColorDot(
                        color: filteredCustom[i].color,
                        size: 36,
                      ),
                      title: Text(
                        filteredCustom[i].name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: AppColors.forestDeep,
                        ),
                      ),
                      subtitle: Text(
                        '${filteredCustom[i].hex} · ${filteredCustom[i].finish} · LRV ${filteredCustom[i].lrv}%',
                        style: theme.textTheme.bodySmall,
                      ),
                      onTap: () => _previewColor(filteredCustom[i]),
                      trailing: IconButton(
                        tooltip: 'Delete colour',
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.inkMuted,
                        ),
                        onPressed: () =>
                            state.deleteCustomColor(filteredCustom[i].id),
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

class _MiniStatCard extends StatelessWidget {
  const _MiniStatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.caption,
  });

  final IconData icon;
  final String label;
  final String value;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AtelierCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: AppColors.sageTint,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.goldBorder),
                ),
                child: Icon(icon, size: 16, color: AppColors.forestDeep),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.inkMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: AppColors.forestDeep,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({
    required this.item,
    required this.timeAgo,
  });

  final ActivityItem item;
  final String timeAgo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: item.hex != null
          ? ColorDot(color: PaintColor.colorFromHex(item.hex!), size: 32)
          : Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(
                color: AppColors.sageTint,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.history_rounded,
                size: 16,
                color: AppColors.forestDeep,
              ),
            ),
      title: Text(
        item.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodyLarge?.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.forestDeep,
        ),
      ),
      subtitle: Text(
        '${item.category} · $timeAgo',
        style: theme.textTheme.bodySmall,
      ),
      trailing: AtelierPill(
        label: item.category,
        backgroundColor: AppColors.ivoryRecessed,
        foregroundColor: AppColors.inkMuted,
      ),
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
