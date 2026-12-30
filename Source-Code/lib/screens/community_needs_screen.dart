import 'package:material_ui/material_ui.dart';

import '../models/community_need.dart';
import '../services/needs_repository.dart';
import '../state/home_state.dart';
import '../theme/app_theme.dart';
import '../widgets/assetra_logo.dart';
import '../widgets/atelier_components.dart';

/// Community Needs page to report new requests, browse needs, and track status.
class CommunityNeedsScreen extends StatefulWidget {
  const CommunityNeedsScreen({
    super.key,
    required this.state,
    required this.repository,
  });

  final HomeState state;
  final NeedsRepository repository;

  @override
  State<CommunityNeedsScreen> createState() => _CommunityNeedsScreenState();
}

class _CommunityNeedsScreenState extends State<CommunityNeedsScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  NeedStatus? _statusFilter;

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

  List<CommunityNeed> _filterNeeds(List<CommunityNeed> source) {
    return source.where((need) {
      final statusMatch =
          _statusFilter == null || need.status == _statusFilter;
      final queryMatch = _query.isEmpty ||
          need.title.toLowerCase().contains(_query) ||
          need.category.toLowerCase().contains(_query) ||
          need.location.toLowerCase().contains(_query) ||
          need.requesterName.toLowerCase().contains(_query);
      return statusMatch && queryMatch;
    }).toList();
  }

  Future<void> _openReportSheet() async {
    final created = await showModalBottomSheet<CommunityNeed>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.ivoryCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _ReportNeedSheet(state: widget.state),
    );
    if (created == null || !mounted) return;
    await widget.repository.submitNeed(created);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Submitted "${created.title}" (${created.status.label})'),
        ),
      );
  }

  Future<void> _openStatusTracker(CommunityNeed need) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.ivoryCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => _NeedTrackerSheet(
        need: need,
        onChangeStatus: (newStatus) async {
          await widget.repository.updateStatus(need.id, newStatus);
          if (sheetContext.mounted) Navigator.of(sheetContext).pop();
        },
      ),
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
          key: const Key('community-needs-screen'),
          appBar: AppBar(
            leadingWidth: 52,
            leading: canPop
                ? IconButton(
                    key: const Key('needs-back'),
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                  )
                : const Padding(
                    padding: EdgeInsets.only(left: AppSpacing.md),
                    child: Center(child: AssetraLogo(size: 32)),
                  ),
            titleSpacing: canPop ? 4 : 10,
            title: const Text('Community Needs'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: AtelierPill(
                  label: isLive ? 'Firebase Live' : 'Studio Queue',
                  icon: isLive
                      ? Icons.cloud_done_outlined
                      : Icons.track_changes_rounded,
                  backgroundColor:
                      isLive ? AppColors.sageTint : AppColors.goldTint,
                  foregroundColor: AppColors.forestDeep,
                  borderColor: AppColors.goldBorder,
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            key: const Key('needs-report-fab'),
            onPressed: _openReportSheet,
            backgroundColor: AppColors.forest,
            foregroundColor: AppColors.ivoryCard,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: AppColors.goldBorder),
            ),
            icon: const Icon(
              Icons.campaign_outlined,
              color: AppColors.goldBright,
            ),
            label: const Text('Report Need'),
          ),
          body: StreamBuilder<List<CommunityNeed>>(
            stream: widget.repository.watchNeeds(),
            initialData: widget.repository.currentNeeds,
            builder: (context, snapshot) {
              final allNeeds = snapshot.data ?? widget.repository.currentNeeds;
              final openCount =
                  allNeeds.where((n) => n.status == NeedStatus.open).length;
              final reviewCount =
                  allNeeds.where((n) => n.status == NeedStatus.inReview).length;
              final doneCount = allNeeds
                  .where((n) => n.status == NeedStatus.fulfilled)
                  .length;
              final items = _filterNeeds(allNeeds);

              return ListView(
                key: const Key('needs-scroll'),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  6,
                  AppSpacing.md,
                  88,
                ),
                children: [
                  // Summary Metrics Card
                  AtelierCard(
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
                              Icons.volunteer_activism_outlined,
                              size: 16,
                              color: AppColors.goldBright,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'REQUEST TRACKER',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: AppColors.goldBright,
                                  letterSpacing: 1.2,
                                ),
                              ),
                            ),
                            AtelierPill(
                              label: '${allNeeds.length} total',
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.12),
                              foregroundColor: AppColors.ivoryCard,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        IntrinsicHeight(
                          child: Row(
                            children: [
                              Expanded(
                                child: _NeedMetric(
                                  value: '$openCount',
                                  label: 'Open',
                                ),
                              ),
                              const VerticalDivider(
                                color: Color(0x44C69C43),
                                indent: 4,
                                endIndent: 4,
                              ),
                              Expanded(
                                child: _NeedMetric(
                                  value: '$reviewCount',
                                  label: 'In Review',
                                ),
                              ),
                              const VerticalDivider(
                                color: Color(0x44C69C43),
                                indent: 4,
                                endIndent: 4,
                              ),
                              Expanded(
                                child: _NeedMetric(
                                  value: '$doneCount',
                                  label: 'Fulfilled',
                                ),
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
                    key: const Key('needs-search'),
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search needs, locations or categories',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear needs search',
                              onPressed: _searchController.clear,
                              icon: const Icon(Icons.close_rounded, size: 18),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Status Filter Chips
                  Wrap(
                    key: const Key('needs-filters'),
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _StatusFilterChip(
                        key: const Key('needs-filter-all'),
                        label: 'All',
                        selected: _statusFilter == null,
                        onTap: () => setState(() => _statusFilter = null),
                      ),
                      for (final status in NeedStatus.values)
                        _StatusFilterChip(
                          key: Key(
                            'needs-filter-${status.label.toLowerCase().replaceAll(' ', '-')}',
                          ),
                          label: status.label,
                          selected: _statusFilter == status,
                          onTap: () => setState(() => _statusFilter = status),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  if (items.isEmpty)
                    AtelierCard(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.inbox_outlined,
                            size: 38,
                            color: AppColors.forest,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'No matching community requests',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _statusFilter = null);
                            },
                            child: const Text('Show all requests'),
                          ),
                        ],
                      ),
                    )
                  else
                    for (var i = 0; i < items.length; i++) ...[
                      if (i > 0) const SizedBox(height: 12),
                      _NeedRequestCard(
                        need: items[i],
                        onTap: () => _openStatusTracker(items[i]),
                        onAdvanceStatus: () {
                          final next = switch (items[i].status) {
                            NeedStatus.open => NeedStatus.inReview,
                            NeedStatus.inReview => NeedStatus.fulfilled,
                            NeedStatus.fulfilled => NeedStatus.open,
                          };
                          widget.repository.updateStatus(items[i].id, next);
                        },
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

class _NeedMetric extends StatelessWidget {
  const _NeedMetric({required this.value, required this.label});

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
        const SizedBox(height: 2),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: AppColors.sageTint,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _StatusFilterChip extends StatelessWidget {
  const _StatusFilterChip({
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
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          color: selected ? AppColors.ivoryCard : AppColors.forestDeep,
          fontWeight: FontWeight.w600,
          fontSize: 12.5,
        ),
      ),
      selected: selected,
      showCheckmark: false,
      selectedColor: AppColors.forest,
      backgroundColor: AppColors.ivoryCard,
      side: BorderSide(
        color: selected ? AppColors.gold : AppColors.hairline,
      ),
      onSelected: (_) => onTap(),
    );
  }
}

class _NeedRequestCard extends StatelessWidget {
  const _NeedRequestCard({
    required this.need,
    required this.onTap,
    required this.onAdvanceStatus,
  });

  final CommunityNeed need;
  final VoidCallback onTap;
  final VoidCallback onAdvanceStatus;

  Color _urgencyBg(NeedUrgency urgency) => switch (urgency) {
        NeedUrgency.high => const Color(0xFFFBECE9),
        NeedUrgency.medium => AppColors.goldTint,
        NeedUrgency.low => AppColors.sageTint,
      };

  Color _urgencyFg(NeedUrgency urgency) => switch (urgency) {
        NeedUrgency.high => AppColors.roseHeart,
        NeedUrgency.medium => AppColors.goldDeep,
        NeedUrgency.low => AppColors.forestDeep,
      };

  String _nextActionLabel(NeedStatus status) => switch (status) {
        NeedStatus.open => 'Mark In Review',
        NeedStatus.inReview => 'Mark Fulfilled',
        NeedStatus.fulfilled => 'Reopen',
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AtelierCard(
      key: Key('need-card-${need.id}'),
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.card),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        AtelierPill(
                          label: need.category,
                          backgroundColor: AppColors.ivoryRecessed,
                          foregroundColor: AppColors.forestDeep,
                        ),
                        AtelierPill(
                          label: '${need.urgency.label} Priority',
                          backgroundColor: _urgencyBg(need.urgency),
                          foregroundColor: _urgencyFg(need.urgency),
                        ),
                      ],
                    ),
                    AtelierPill(
                      key: Key('need-status-pill-${need.id}'),
                      label: need.status.label,
                      backgroundColor: need.status == NeedStatus.fulfilled
                          ? AppColors.forest
                          : AppColors.goldTint,
                      foregroundColor: need.status == NeedStatus.fulfilled
                          ? AppColors.ivoryCard
                          : AppColors.forestDeep,
                      borderColor: AppColors.goldBorder,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                need.title,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: AppColors.forestDeep,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                need.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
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
                      '${need.location} · by ${need.requesterName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // 3-step Status Tracker bar
              _NeedStatusTracker(status: need.status),
              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TextButton.icon(
                      key: Key('need-track-${need.id}'),
                      onPressed: onTap,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: const Icon(Icons.timeline_rounded, size: 16),
                      label: const Text('Track Timeline'),
                    ),
                    OutlinedButton(
                      key: Key('need-advance-${need.id}'),
                      onPressed: onAdvanceStatus,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(_nextActionLabel(need.status)),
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

class _NeedStatusTracker extends StatelessWidget {
  const _NeedStatusTracker({required this.status});

  final NeedStatus status;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < NeedStatus.values.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Container(
                height: 2.5,
                color: status.stepIndex >= i
                    ? AppColors.gold
                    : AppColors.hairline,
              ),
            ),
          _TrackerNode(
            label: NeedStatus.values[i].label,
            reached: status.stepIndex >= i,
            current: status.stepIndex == i,
          ),
        ],
      ],
    );
  }
}

class _TrackerNode extends StatelessWidget {
  const _TrackerNode({
    required this.label,
    required this.reached,
    required this.current,
  });

  final String label;
  final bool reached;
  final bool current;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: reached ? AppColors.forest : AppColors.ivoryRecessed,
            shape: BoxShape.circle,
            border: Border.all(
              color: current ? AppColors.gold : AppColors.hairline,
              width: current ? 2 : 1,
            ),
          ),
          child: Icon(
            reached ? Icons.check_rounded : Icons.circle,
            size: reached ? 13 : 6,
            color: reached ? AppColors.goldBright : AppColors.inkSubtle,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: current ? FontWeight.w700 : FontWeight.w500,
            color: reached ? AppColors.forestDeep : AppColors.inkSubtle,
          ),
        ),
      ],
    );
  }
}

class _NeedTrackerSheet extends StatelessWidget {
  const _NeedTrackerSheet({
    required this.need,
    required this.onChangeStatus,
  });

  final CommunityNeed need;
  final ValueChanged<NeedStatus> onChangeStatus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        key: const Key('need-status-sheet'),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              need.title,
              style: theme.textTheme.titleLarge?.copyWith(
                color: AppColors.forestDeep,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${need.category} · ${need.location}',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            _NeedStatusTracker(status: need.status),
            const SizedBox(height: 18),
            Text(
              'Update Request Status',
              style: theme.textTheme.titleMedium?.copyWith(fontSize: 14.5),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final status in NeedStatus.values)
                  ChoiceChip(
                    key: Key(
                      'sheet-status-${status.label.toLowerCase().replaceAll(' ', '-')}',
                    ),
                    label: Text(status.label),
                    selected: need.status == status,
                    selectedColor: AppColors.forest,
                    labelStyle: TextStyle(
                      color: need.status == status
                          ? AppColors.ivoryCard
                          : AppColors.forestDeep,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) => onChangeStatus(status),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportNeedSheet extends StatefulWidget {
  const _ReportNeedSheet({required this.state});

  final HomeState state;

  @override
  State<_ReportNeedSheet> createState() => _ReportNeedSheetState();
}

class _ReportNeedSheetState extends State<_ReportNeedSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();

  String _category = 'Wall Paint';
  NeedUrgency _urgency = NeedUrgency.medium;

  static const _categories = [
    'Wall Paint',
    'Interior Tools',
    'Colour Consult',
    'Lighting Check',
    'Other',
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final need = CommunityNeed(
      id: 'need-${DateTime.now().microsecondsSinceEpoch}',
      title: _titleController.text.trim(),
      category: _category,
      description: _descriptionController.text.trim(),
      location: _locationController.text.trim(),
      urgency: _urgency,
      status: NeedStatus.open,
      requesterName: widget.state.userName ??
          (widget.state.isGuest ? 'Guest Member' : 'Assetra Member'),
      requesterEmail: widget.state.userEmail ?? '',
      createdAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    Navigator.of(context).pop(need);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 18, 20, 20 + bottomInset),
        child: SingleChildScrollView(
          key: const Key('report-need-sheet'),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Report a Community Need',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('need-title-input'),
                  controller: _titleController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Request title',
                    hintText: 'Warm Ivory sample for studio hall',
                  ),
                  validator: (v) => (v?.trim().length ?? 0) < 3
                      ? 'Enter a request title'
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: const Key('need-category-input'),
                  initialValue: _category,
                  isExpanded: true,
                  dropdownColor: AppColors.ivoryCard,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: _categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _category = v);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('need-location-input'),
                  controller: _locationController,
                  decoration: const InputDecoration(
                    labelText: 'Location',
                    hintText: 'Indiranagar · Bengaluru',
                  ),
                  validator: (v) => (v?.trim().isEmpty ?? true)
                      ? 'Location is required'
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<NeedUrgency>(
                  key: const Key('need-urgency-input'),
                  initialValue: _urgency,
                  isExpanded: true,
                  dropdownColor: AppColors.ivoryCard,
                  decoration: const InputDecoration(labelText: 'Priority'),
                  items: NeedUrgency.values
                      .map(
                        (u) => DropdownMenuItem(
                          value: u,
                          child: Text(u.label),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _urgency = v);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('need-description-input'),
                  controller: _descriptionController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Details',
                    hintText: 'Describe the paint finish, quantity or help needed...',
                  ),
                  validator: (v) => (v?.trim().length ?? 0) < 5
                      ? 'Enter request details'
                      : null,
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  key: const Key('need-submit-button'),
                  onPressed: _submit,
                  icon: const Icon(
                    Icons.send_rounded,
                    color: AppColors.goldBright,
                    size: 18,
                  ),
                  label: const Text('Submit Request'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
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
