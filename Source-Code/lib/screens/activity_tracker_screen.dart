import 'package:material_ui/material_ui.dart';

import '../models/activity_record.dart';
import '../services/activity_repository.dart';
import '../services/learning_repository.dart';
import '../state/home_state.dart';
import '../theme/app_theme.dart';
import '../widgets/assetra_logo.dart';
import '../widgets/atelier_components.dart';

/// Shows user contributions, completed tasks, volunteer hours, and activity history.
class ActivityTrackerScreen extends StatefulWidget {
  const ActivityTrackerScreen({
    super.key,
    required this.state,
    required this.repository,
    this.learningRepository,
  });

  final HomeState state;
  final ActivityRepository repository;
  final LearningRepository? learningRepository;

  @override
  State<ActivityTrackerScreen> createState() => _ActivityTrackerScreenState();
}

class _ActivityTrackerScreenState extends State<ActivityTrackerScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  TrackerEntryType? _typeFilter;

  @override
  void initState() {
    super.initState();
    widget.repository.load();
    widget.learningRepository?.load();
    _searchController.addListener(() {
      setState(() => _query = _searchController.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatHours(double hours) {
    if (hours == hours.roundToDouble()) {
      return hours.toInt().toString();
    }
    return hours.toStringAsFixed(1);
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

  List<TrackerEntry> _buildHistory(List<TrackerEntry> repoEntries) {
    final mappedStudio = widget.state.activities.map((item) {
      final isContribution =
          item.category == 'Custom Mix' || item.category == 'Favourite';
      return TrackerEntry(
        id: 'studio-${item.id}',
        title: item.title,
        detail: 'Studio ${item.category} action',
        type: isContribution
            ? TrackerEntryType.contribution
            : TrackerEntryType.task,
        hoursLogged: 0,
        location: 'Assetra Studio',
        timestampMs: item.timestampMs,
      );
    });

    final all = <TrackerEntry>[...repoEntries, ...mappedStudio]
      ..sort((a, b) => b.timestampMs.compareTo(a.timestampMs));
    return all;
  }

  List<TrackerEntry> _filterHistory(List<TrackerEntry> source) {
    return source.where((entry) {
      final typeMatch = _typeFilter == null || entry.type == _typeFilter;
      final queryMatch = _query.isEmpty ||
          entry.title.toLowerCase().contains(_query) ||
          entry.detail.toLowerCase().contains(_query) ||
          entry.location.toLowerCase().contains(_query);
      return typeMatch && queryMatch;
    }).toList();
  }

  Future<void> _openLogSheet() async {
    final created = await showModalBottomSheet<TrackerEntry>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.ivoryCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _LogActivitySheet(),
    );
    if (created == null || !mounted) return;
    await widget.repository.logEntry(created);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('Logged "${created.title}"')),
      );
  }

  Future<void> _toggleTask(TrackerTask task) async {
    final updated = await widget.repository.toggleTask(task.id);
    if (updated == null || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            updated.completed
                ? 'Completed "${updated.title}" (+${_formatHours(updated.hoursCredit)}h)'
                : 'Reopened "${updated.title}"',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canPop = Navigator.of(context).canPop();
    final isLive = widget.repository.isFirestoreConnected;
    final listenable = widget.learningRepository != null
        ? Listenable.merge([
            widget.repository,
            widget.state,
            widget.learningRepository!,
          ])
        : Listenable.merge([widget.repository, widget.state]);

    return AnimatedBuilder(
      animation: listenable,
      builder: (context, _) {
        final tasks = widget.repository.currentTasks;
        final doneStudioTasks = widget.repository.completedTaskCount;
        final learningDone = widget.learningRepository?.completedCount ?? 0;
        final completedTasksCount = doneStudioTasks + learningDone;

        return Scaffold(
          key: const Key('activity-tracker-screen'),
          appBar: AppBar(
            leadingWidth: 52,
            leading: canPop
                ? IconButton(
                    key: const Key('tracker-back'),
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                  )
                : const Padding(
                    padding: EdgeInsets.only(left: AppSpacing.md),
                    child: Center(child: AssetraLogo(size: 32)),
                  ),
            titleSpacing: canPop ? 4 : 10,
            title: const Text('Activity Tracker'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: AtelierPill(
                  label: isLive ? 'Firebase Sync' : 'Studio Log',
                  icon: isLive
                      ? Icons.cloud_done_outlined
                      : Icons.timeline_rounded,
                  backgroundColor:
                      isLive ? AppColors.sageTint : AppColors.goldTint,
                  foregroundColor: AppColors.forestDeep,
                  borderColor: AppColors.goldBorder,
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            key: const Key('tracker-log-fab'),
            onPressed: _openLogSheet,
            backgroundColor: AppColors.forest,
            foregroundColor: AppColors.ivoryCard,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: AppColors.goldBorder),
            ),
            icon: const Icon(
              Icons.add_task_rounded,
              color: AppColors.goldBright,
            ),
            label: const Text('Log Activity'),
          ),
          body: StreamBuilder<List<TrackerEntry>>(
            stream: widget.repository.watchEntries(),
            initialData: widget.repository.currentEntries,
            builder: (context, snapshot) {
              final repoEntries =
                  snapshot.data ?? widget.repository.currentEntries;
              final allHistory = _buildHistory(repoEntries);
              final filteredHistory = _filterHistory(allHistory);

              final loggedContributions = repoEntries
                  .where((e) => e.type == TrackerEntryType.contribution)
                  .length;
              final totalContributions =
                  loggedContributions + widget.state.customColors.length;
              final totalHours = repoEntries.fold<double>(
                0.0,
                (total, e) => total + e.hoursLogged,
              );
              const double monthlyHoursGoal = 10.0;
              final goalProgress =
                  (totalHours / monthlyHoursGoal).clamp(0.0, 1.0);

              return ListView(
                key: const Key('tracker-scroll'),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  6,
                  AppSpacing.md,
                  88,
                ),
                children: [
                  // Overview Metrics Card
                  AtelierCard(
                    key: const Key('tracker-summary-card'),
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
                              Icons.insights_rounded,
                              size: 16,
                              color: AppColors.goldBright,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'USER IMPACT & ACTIVITY',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: AppColors.goldBright,
                                  letterSpacing: 1.1,
                                ),
                              ),
                            ),
                            AtelierPill(
                              label: '${allHistory.length} events',
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.14),
                              foregroundColor: AppColors.ivoryCard,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        IntrinsicHeight(
                          child: Row(
                            children: [
                              Expanded(
                                child: _ImpactMetric(
                                  valueKey: const Key(
                                    'tracker-contributions-count',
                                  ),
                                  value: '$totalContributions',
                                  label: 'Contributions',
                                ),
                              ),
                              const VerticalDivider(
                                color: Color(0x44C69C43),
                                indent: 4,
                                endIndent: 4,
                              ),
                              Expanded(
                                child: _ImpactMetric(
                                  valueKey: const Key('tracker-tasks-count'),
                                  value: '$completedTasksCount',
                                  label: 'Tasks Done',
                                ),
                              ),
                              const VerticalDivider(
                                color: Color(0x44C69C43),
                                indent: 4,
                                endIndent: 4,
                              ),
                              Expanded(
                                child: _ImpactMetric(
                                  valueKey: const Key('tracker-hours-count'),
                                  value: '${_formatHours(totalHours)}h',
                                  label: 'Volunteer Hrs',
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Volunteer Hours Goal',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppColors.sageTint,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${_formatHours(totalHours)} / 10h',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.goldBright,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                          child: LinearProgressIndicator(
                            value: goalProgress,
                            minHeight: 7,
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.16),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.goldBright,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Tasks & Milestones Section
                  AtelierSectionHeader(
                    title: 'Tasks & Milestones',
                    subtitle:
                        '$doneStudioTasks of ${tasks.length} studio tasks completed',
                  ),
                  AtelierCard(
                    key: const Key('tracker-tasks-section'),
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      children: [
                        for (var i = 0; i < tasks.length; i++) ...[
                          if (i > 0)
                            const Divider(height: 1, indent: 16, endIndent: 16),
                          CheckboxListTile(
                            key: Key('tracker-task-${tasks[i].id}'),
                            value: tasks[i].completed,
                            activeColor: AppColors.forest,
                            controlAffinity: ListTileControlAffinity.leading,
                            onChanged: (_) => _toggleTask(tasks[i]),
                            title: Text(
                              tasks[i].title,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: tasks[i].completed
                                    ? AppColors.inkMuted
                                    : AppColors.ink,
                                fontWeight: FontWeight.w600,
                                decoration: tasks[i].completed
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            subtitle: Text(
                              '${tasks[i].category} · +${_formatHours(tasks[i].hoursCredit)}h volunteer credit',
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Activity History Section
                  const AtelierSectionHeader(
                    title: 'Activity History',
                    subtitle: 'Timeline of contributions, tasks, and volunteer shifts',
                  ),

                  TextField(
                    key: const Key('tracker-search'),
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search contributions, tasks or locations',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear history search',
                              onPressed: _searchController.clear,
                              icon: const Icon(Icons.close_rounded, size: 18),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  Wrap(
                    key: const Key('tracker-filters'),
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _TrackerFilterChip(
                        key: const Key('tracker-filter-all'),
                        label: 'All',
                        selected: _typeFilter == null,
                        onTap: () => setState(() => _typeFilter = null),
                      ),
                      for (final t in TrackerEntryType.values)
                        _TrackerFilterChip(
                          key: Key('tracker-filter-${t.name}'),
                          label: t.label,
                          selected: _typeFilter == t,
                          onTap: () => setState(() => _typeFilter = t),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  if (filteredHistory.isEmpty)
                    AtelierCard(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.history_toggle_off_rounded,
                            size: 38,
                            color: AppColors.forest,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'No matching activity entries',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _typeFilter = null);
                            },
                            child: const Text('Show all activity'),
                          ),
                        ],
                      ),
                    )
                  else
                    for (var i = 0; i < filteredHistory.length; i++) ...[
                      if (i > 0) const SizedBox(height: 12),
                      _HistoryEntryCard(
                        entry: filteredHistory[i],
                        timeLabel:
                            _formatTimestamp(filteredHistory[i].timestampMs),
                        hoursLabel: filteredHistory[i].hoursLogged > 0
                            ? '+${_formatHours(filteredHistory[i].hoursLogged)}h'
                            : null,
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

class _ImpactMetric extends StatelessWidget {
  const _ImpactMetric({
    required this.valueKey,
    required this.value,
    required this.label,
  });

  final Key valueKey;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          key: valueKey,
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

class _TrackerFilterChip extends StatelessWidget {
  const _TrackerFilterChip({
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

class _HistoryEntryCard extends StatelessWidget {
  const _HistoryEntryCard({
    required this.entry,
    required this.timeLabel,
    this.hoursLabel,
  });

  final TrackerEntry entry;
  final String timeLabel;
  final String? hoursLabel;

  Color _typeBg(TrackerEntryType type) => switch (type) {
        TrackerEntryType.contribution => AppColors.goldTint,
        TrackerEntryType.task => AppColors.sageTint,
        TrackerEntryType.volunteer => AppColors.forest,
      };

  Color _typeFg(TrackerEntryType type) => switch (type) {
        TrackerEntryType.volunteer => AppColors.ivoryCard,
        _ => AppColors.forestDeep,
      };

  IconData _typeIcon(TrackerEntryType type) => switch (type) {
        TrackerEntryType.contribution => Icons.palette_outlined,
        TrackerEntryType.task => Icons.task_alt_rounded,
        TrackerEntryType.volunteer => Icons.volunteer_activism_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AtelierCard(
      key: Key('tracker-entry-${entry.id}'),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AtelierPill(
                label: entry.type.label,
                icon: _typeIcon(entry.type),
                backgroundColor: _typeBg(entry.type),
                foregroundColor: _typeFg(entry.type),
                borderColor: AppColors.goldBorder,
              ),
              if (hoursLabel != null)
                AtelierPill(
                  label: hoursLabel!,
                  icon: Icons.schedule_rounded,
                  backgroundColor: AppColors.ivoryRecessed,
                  foregroundColor: AppColors.forestDeep,
                ),
              Text(
                timeLabel,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            entry.title,
            style: theme.textTheme.titleMedium?.copyWith(
              color: AppColors.forestDeep,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (entry.detail.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              entry.detail,
              style: theme.textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: 8),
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
                  entry.location,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LogActivitySheet extends StatefulWidget {
  const _LogActivitySheet();

  @override
  State<_LogActivitySheet> createState() => _LogActivitySheetState();
}

class _LogActivitySheetState extends State<_LogActivitySheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _hoursController = TextEditingController(text: '2.0');
  final _locationController = TextEditingController();
  final _detailController = TextEditingController();
  TrackerEntryType _type = TrackerEntryType.volunteer;

  @override
  void dispose() {
    _titleController.dispose();
    _hoursController.dispose();
    _locationController.dispose();
    _detailController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final parsedHours = double.tryParse(_hoursController.text.trim()) ?? 0.0;
    final entry = TrackerEntry(
      id: 'entry-${DateTime.now().microsecondsSinceEpoch}',
      title: _titleController.text.trim(),
      detail: _detailController.text.trim(),
      type: _type,
      hoursLogged: parsedHours,
      location: _locationController.text.trim(),
      timestampMs: DateTime.now().millisecondsSinceEpoch,
    );
    Navigator.of(context).pop(entry);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 18, 20, 20 + bottomInset),
        child: SingleChildScrollView(
          key: const Key('log-activity-sheet'),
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
                        'Log Activity or Hours',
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
                DropdownButtonFormField<TrackerEntryType>(
                  key: const Key('activity-type-input'),
                  initialValue: _type,
                  isExpanded: true,
                  dropdownColor: AppColors.ivoryCard,
                  decoration: const InputDecoration(labelText: 'Activity Type'),
                  items: TrackerEntryType.values
                      .map(
                        (t) => DropdownMenuItem(
                          value: t,
                          child: Text(t.label),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _type = v);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('activity-title-input'),
                  controller: _titleController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Activity Title',
                    hintText: 'Youth Reading Room Coat Shift',
                  ),
                  validator: (v) => (v?.trim().length ?? 0) < 3
                      ? 'Enter an activity title'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('activity-hours-input'),
                  controller: _hoursController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Volunteer Hours (0 if none)',
                    hintText: '2.0',
                  ),
                  validator: (v) {
                    final parsed = double.tryParse(v?.trim() ?? '');
                    if (parsed == null || parsed < 0) {
                      return 'Enter 0 or positive hours';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('activity-location-input'),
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
                TextFormField(
                  key: const Key('activity-detail-input'),
                  controller: _detailController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Summary Notes',
                    hintText: 'Share materials donated or tasks completed...',
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  key: const Key('activity-submit-button'),
                  onPressed: _submit,
                  icon: const Icon(
                    Icons.check_circle_outline_rounded,
                    color: AppColors.goldBright,
                    size: 18,
                  ),
                  label: const Text('Save Activity'),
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
