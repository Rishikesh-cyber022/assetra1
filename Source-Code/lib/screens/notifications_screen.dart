import 'package:material_ui/material_ui.dart';

import '../models/app_notification.dart';
import '../services/notifications_repository.dart';
import '../state/home_state.dart';
import '../theme/app_theme.dart';
import '../widgets/assetra_logo.dart';
import '../widgets/atelier_components.dart';

enum _NotificationFilter {
  all('All'),
  unread('Unread'),
  assets('Assets Update'),
  requests('Community Request'),
  alerts('Important Alert');

  const _NotificationFilter(this.label);

  final String label;
}

/// Notifications inbox showing asset updates, community requests, and alerts.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({
    super.key,
    required this.state,
    required this.repository,
  });

  final HomeState state;
  final NotificationsRepository repository;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  _NotificationFilter _filter = _NotificationFilter.all;

  @override
  void initState() {
    super.initState();
    widget.repository.load();
    _searchController.addListener(() {
      setState(() => _query = _searchController.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatTimestamp(int timestampMs) {
    if (timestampMs <= 0) return 'Recently';
    final diff = DateTime.now().millisecondsSinceEpoch - timestampMs;
    if (diff < 60 * 1000) return 'Just now';
    final mins = diff ~/ (60 * 1000);
    if (mins < 60) return '${mins}m ago';
    final hours = mins ~/ 60;
    if (hours < 24) return '${hours}h ago';
    final days = hours ~/ 24;
    if (days <= 14) return '${days}d ago';
    final dt = DateTime.fromMillisecondsSinceEpoch(timestampMs);
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  List<AppNotification> _filterItems(List<AppNotification> source) {
    return source.where((item) {
      final filterMatch = switch (_filter) {
        _NotificationFilter.all => true,
        _NotificationFilter.unread => !item.isRead,
        _NotificationFilter.assets =>
          item.category == NotificationCategory.assetUpdate,
        _NotificationFilter.requests =>
          item.category == NotificationCategory.communityRequest,
        _NotificationFilter.alerts =>
          item.category == NotificationCategory.importantAlert,
      };
      if (!filterMatch) return false;
      if (_query.isEmpty) return true;
      return item.title.toLowerCase().contains(_query) ||
          item.message.toLowerCase().contains(_query) ||
          item.location.toLowerCase().contains(_query) ||
          item.category.label.toLowerCase().contains(_query);
    }).toList();
  }

  Future<void> _toggleRead(AppNotification item) async {
    await widget.repository.toggleReadStatus(item.id);
    if (!mounted) return;
    final nextRead = !item.isRead;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            nextRead
                ? 'Marked "${item.title}" as read'
                : 'Marked "${item.title}" as unread',
          ),
        ),
      );
  }

  Future<void> _markAllRead() async {
    await widget.repository.markAllRead();
    widget.state.markNotificationsRead();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Marked all notifications as read')),
      );
  }

  Future<void> _openNotificationDetail(AppNotification item) async {
    if (!item.isRead) {
      await widget.repository.setReadStatus(item.id, isRead: true);
    }
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.ivoryCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        return SafeArea(
          child: Padding(
            key: const Key('notification-detail-sheet'),
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    AtelierPill(
                      label: item.category.label,
                      backgroundColor: AppColors.sageTint,
                      foregroundColor: AppColors.forestDeep,
                    ),
                    AtelierPill(
                      label: _formatTimestamp(item.timestampMs),
                      backgroundColor: AppColors.ivoryRecessed,
                      foregroundColor: AppColors.inkMuted,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  item.title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: AppColors.forestDeep,
                  ),
                ),
                const SizedBox(height: 8),
                Text(item.message, style: theme.textTheme.bodyMedium),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: AppColors.forest,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        item.location,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  key: Key('detail-mark-unread-${item.id}'),
                  onPressed: () async {
                    await widget.repository.setReadStatus(
                      item.id,
                      isRead: false,
                    );
                    if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                  },
                  icon: const Icon(Icons.mark_email_unread_outlined, size: 17),
                  label: const Text('Mark Unread'),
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
    final canPop = Navigator.of(context).canPop();
    final isLive = widget.repository.isFirestoreConnected;

    return AnimatedBuilder(
      animation: widget.repository,
      builder: (context, _) {
        return Scaffold(
          key: const Key('notifications-screen'),
          appBar: AppBar(
            leadingWidth: 52,
            leading: canPop
                ? IconButton(
                    key: const Key('notifications-back'),
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                  )
                : const Padding(
                    padding: EdgeInsets.only(left: AppSpacing.md),
                    child: Center(child: AssetraLogo(size: 32)),
                  ),
            titleSpacing: canPop ? 4 : 10,
            title: const Text('Notifications'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: AtelierPill(
                  label: isLive ? 'Firebase Sync' : 'Studio Inbox',
                  icon: isLive
                      ? Icons.cloud_done_outlined
                      : Icons.notifications_outlined,
                  backgroundColor:
                      isLive ? AppColors.sageTint : AppColors.goldTint,
                  foregroundColor: AppColors.forestDeep,
                  borderColor: AppColors.goldBorder,
                ),
              ),
            ],
          ),
          body: StreamBuilder<List<AppNotification>>(
            stream: widget.repository.watchNotifications(),
            initialData: widget.repository.currentNotifications,
            builder: (context, snapshot) {
              final allItems =
                  snapshot.data ?? widget.repository.currentNotifications;
              final unreadCount =
                  allItems.where((n) => !n.isRead).length;
              final assetsCount = allItems
                  .where((n) => n.category == NotificationCategory.assetUpdate)
                  .length;
              final requestsCount = allItems
                  .where(
                    (n) =>
                        n.category == NotificationCategory.communityRequest,
                  )
                  .length;
              final alertsCount = allItems
                  .where(
                    (n) => n.category == NotificationCategory.importantAlert,
                  )
                  .length;
              final visible = _filterItems(allItems);

              return ListView(
                key: const Key('notifications-scroll'),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  6,
                  AppSpacing.md,
                  28,
                ),
                children: [
                  // Inbox Summary Card
                  AtelierCard(
                    key: const Key('notifications-summary-card'),
                    padding: const EdgeInsets.all(16),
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
                              Icons.notifications_active_outlined,
                              size: 16,
                              color: AppColors.goldBright,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'INBOX & ALERTS',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: AppColors.goldBright,
                                  letterSpacing: 1.1,
                                ),
                              ),
                            ),
                            AtelierPill(
                              key: const Key('notifications-unread-badge'),
                              label: '$unreadCount unread',
                              backgroundColor: unreadCount > 0
                                  ? AppColors.goldTint
                                  : Colors.white.withValues(alpha: 0.14),
                              foregroundColor: unreadCount > 0
                                  ? AppColors.forestDeep
                                  : AppColors.ivoryCard,
                              borderColor: AppColors.goldBorder,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        IntrinsicHeight(
                          child: Row(
                            children: [
                              Expanded(
                                child: _InboxMetric(
                                  value: '$assetsCount',
                                  label: 'Assets',
                                ),
                              ),
                              const VerticalDivider(
                                color: Color(0x44C69C43),
                                indent: 4,
                                endIndent: 4,
                              ),
                              Expanded(
                                child: _InboxMetric(
                                  value: '$requestsCount',
                                  label: 'Requests',
                                ),
                              ),
                              const VerticalDivider(
                                color: Color(0x44C69C43),
                                indent: 4,
                                endIndent: 4,
                              ),
                              Expanded(
                                child: _InboxMetric(
                                  value: '$alertsCount',
                                  label: 'Alerts',
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                unreadCount == 0
                                    ? 'All caught up'
                                    : '$unreadCount awaiting review',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppColors.sageTint,
                                ),
                              ),
                              OutlinedButton.icon(
                                key: const Key('notifications-mark-all-read'),
                                onPressed:
                                    unreadCount == 0 ? null : _markAllRead,
                                style: OutlinedButton.styleFrom(
                                  backgroundColor:
                                      Colors.white.withValues(alpha: 0.10),
                                  foregroundColor: AppColors.ivoryCard,
                                  disabledForegroundColor:
                                      AppColors.sageMuted,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  side: BorderSide(
                                    color: AppColors.goldBright
                                        .withValues(alpha: 0.55),
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.done_all_rounded,
                                  size: 16,
                                  color: AppColors.goldBright,
                                ),
                                label: const Text('Mark All Read'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Search Bar
                  TextField(
                    key: const Key('notifications-search'),
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search updates, requests or alerts',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear notification search',
                              onPressed: _searchController.clear,
                              icon: const Icon(Icons.close_rounded, size: 18),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Category & Unread Filter Chips
                  Wrap(
                    key: const Key('notifications-filters'),
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final f in _NotificationFilter.values)
                        _NotificationFilterChip(
                          key: Key('notifications-filter-${f.name}'),
                          label: f.label,
                          selected: _filter == f,
                          onTap: () => setState(() => _filter = f),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  if (visible.isEmpty)
                    AtelierCard(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.notifications_paused_outlined,
                            size: 38,
                            color: AppColors.forest,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'No matching notifications',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _filter = _NotificationFilter.all);
                            },
                            child: const Text('Show all notifications'),
                          ),
                        ],
                      ),
                    )
                  else
                    for (var i = 0; i < visible.length; i++) ...[
                      if (i > 0) const SizedBox(height: 12),
                      _NotificationCard(
                        item: visible[i],
                        timeLabel: _formatTimestamp(visible[i].timestampMs),
                        onTap: () => _openNotificationDetail(visible[i]),
                        onToggleRead: () => _toggleRead(visible[i]),
                      ),
                    ],
                ],
              );
            },
          ),
        );
      },
    );
  }
}

class _InboxMetric extends StatelessWidget {
  const _InboxMetric({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: AppColors.ivoryCard,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.sageTint,
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _NotificationFilterChip extends StatelessWidget {
  const _NotificationFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.forest : AppColors.ivoryCard,
      borderRadius: BorderRadius.circular(AppRadii.pill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            border: Border.all(
              color: selected ? AppColors.goldBorder : AppColors.hairline,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? AppColors.ivoryCard : AppColors.forestDeep,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.item,
    required this.timeLabel,
    required this.onTap,
    required this.onToggleRead,
  });

  final AppNotification item;
  final String timeLabel;
  final VoidCallback onTap;
  final VoidCallback onToggleRead;

  IconData _categoryIcon(NotificationCategory category) => switch (category) {
        NotificationCategory.assetUpdate => Icons.inventory_2_outlined,
        NotificationCategory.communityRequest =>
          Icons.volunteer_activism_outlined,
        NotificationCategory.importantAlert => Icons.warning_amber_rounded,
      };

  Color _categoryBg(NotificationCategory category) => switch (category) {
        NotificationCategory.assetUpdate => AppColors.sageTint,
        NotificationCategory.communityRequest => AppColors.goldTint,
        NotificationCategory.importantAlert => const Color(0xFFFBECE9),
      };

  Color _categoryFg(NotificationCategory category) => switch (category) {
        NotificationCategory.importantAlert => AppColors.roseHeart,
        _ => AppColors.forestDeep,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isUnread = !item.isRead;
    final cardBorder = isUnread
        ? (item.category == NotificationCategory.importantAlert
            ? AppColors.roseHeart.withValues(alpha: 0.45)
            : AppColors.goldBorder)
        : AppColors.hairline;

    return AtelierCard(
      key: Key('notification-card-${item.id}'),
      padding: EdgeInsets.zero,
      backgroundColor: isUnread ? AppColors.ivoryCard : AppColors.ivory,
      borderColor: cardBorder,
      shadows: isUnread ? AppShadows.card : const [],
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.card),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Category Badge + Read/Unread Indicator + Time
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (isUnread)
                    Container(
                      key: Key('notification-unread-dot-${item.id}'),
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: item.category ==
                                NotificationCategory.importantAlert
                            ? AppColors.roseHeart
                            : AppColors.gold,
                        shape: BoxShape.circle,
                      ),
                    ),
                  AtelierPill(
                    label: item.category.label,
                    icon: _categoryIcon(item.category),
                    backgroundColor: _categoryBg(item.category),
                    foregroundColor: _categoryFg(item.category),
                  ),
                  AtelierPill(
                    key: Key('notification-status-pill-${item.id}'),
                    label: isUnread ? 'Unread' : 'Read',
                    backgroundColor: isUnread
                        ? AppColors.forest
                        : AppColors.ivoryRecessed,
                    foregroundColor: isUnread
                        ? AppColors.ivoryCard
                        : AppColors.inkMuted,
                    borderColor: isUnread ? AppColors.goldBorder : null,
                  ),
                  Text(timeLabel, style: theme.textTheme.bodySmall),
                ],
              ),
              const SizedBox(height: 10),

              Text(
                item.title,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: isUnread ? AppColors.forestDeep : AppColors.inkMuted,
                  fontWeight: isUnread ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(item.message, style: theme.textTheme.bodySmall),
              const SizedBox(height: 10),

              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 13.5,
                    color: AppColors.forest,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      item.location,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.end,
                  children: [
                    OutlinedButton.icon(
                      key: Key('notification-toggle-read-${item.id}'),
                      onPressed: onToggleRead,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: Icon(
                        isUnread
                            ? Icons.mark_email_read_outlined
                            : Icons.mark_email_unread_outlined,
                        size: 16,
                      ),
                      label: Text(isUnread ? 'Mark Read' : 'Mark Unread'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
