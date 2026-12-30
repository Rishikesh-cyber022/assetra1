import 'package:material_ui/material_ui.dart';

import '../models/learning_item.dart';
import '../services/learning_repository.dart';
import '../state/home_state.dart';
import '../theme/app_theme.dart';
import '../widgets/assetra_logo.dart';
import '../widgets/atelier_components.dart';

enum _LessonFilter {
  all('All'),
  resource('Resource'),
  tutorial('Tutorial'),
  completed('Completed');

  const _LessonFilter(this.label);

  final String label;
}

/// Assetra Learning Center with guides, interactive tutorials, progress, and badges.
class LearningCenterScreen extends StatefulWidget {
  const LearningCenterScreen({
    super.key,
    required this.state,
    required this.repository,
  });

  final HomeState state;
  final LearningRepository repository;

  @override
  State<LearningCenterScreen> createState() => _LearningCenterScreenState();
}

class _LearningCenterScreenState extends State<LearningCenterScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  _LessonFilter _filter = _LessonFilter.all;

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

  List<LearningItem> _filteredLessons() {
    return LearningRepository.catalog.where((item) {
      final completed = widget.repository.isLessonCompleted(item.id);
      final matchesFilter = switch (_filter) {
        _LessonFilter.all => true,
        _LessonFilter.resource => item.type == LessonType.resource,
        _LessonFilter.tutorial => item.type == LessonType.tutorial,
        _LessonFilter.completed => completed,
      };
      if (!matchesFilter) return false;
      if (_query.isEmpty) return true;
      return item.title.toLowerCase().contains(_query) ||
          item.category.toLowerCase().contains(_query) ||
          item.summary.toLowerCase().contains(_query);
    }).toList();
  }

  void _announceBadges(List<AchievementBadge> gained, {String? fallbackNote}) {
    if (!mounted) return;
    final text = gained.isNotEmpty
        ? 'Unlocked badge: ${gained.map((b) => b.title).join(', ')}'
        : fallbackNote;
    if (text == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _toggleLesson(LearningItem item) async {
    final wasDone = widget.repository.isLessonCompleted(item.id);
    final gained = await widget.repository.toggleLessonComplete(item.id);
    _announceBadges(
      gained,
      fallbackNote: wasDone
          ? 'Marked "${item.title}" in progress'
          : 'Completed "${item.title}"',
    );
  }

  Future<void> _openLesson(LearningItem item) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.ivoryCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => _LessonDetailSheet(
        lesson: item,
        repository: widget.repository,
        onToggleStep: (stepIdx) async {
          final gained = await widget.repository.toggleStep(item.id, stepIdx);
          if (gained.isNotEmpty) {
            _announceBadges(gained);
          }
        },
        onToggleComplete: () async {
          final wasDone = widget.repository.isLessonCompleted(item.id);
          final gained = await widget.repository.toggleLessonComplete(item.id);
          if (sheetContext.mounted && !wasDone) {
            Navigator.of(sheetContext).pop();
          }
          _announceBadges(
            gained,
            fallbackNote: wasDone
                ? 'Marked "${item.title}" in progress'
                : 'Completed "${item.title}"',
          );
        },
      ),
    );
  }

  IconData _badgeIcon(BadgeKind kind) => switch (kind) {
        BadgeKind.scholar => Icons.menu_book_rounded,
        BadgeKind.brush => Icons.brush_outlined,
        BadgeKind.science => Icons.light_mode_outlined,
        BadgeKind.eco => Icons.eco_outlined,
        BadgeKind.trophy => Icons.emoji_events_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canPop = Navigator.of(context).canPop();
    final isLive = widget.repository.isFirestoreConnected;

    return AnimatedBuilder(
      animation: widget.repository,
      builder: (context, _) {
        final lessons = _filteredLessons();
        final completed = widget.repository.completedCount;
        final total = widget.repository.totalCount;
        final percent = (widget.repository.progressRatio * 100).round();
        final badgeCount = widget.repository.unlockedBadgeCount;
        final totalBadges = LearningRepository.badges.length;

        return Scaffold(
          key: const Key('learning-center-screen'),
          appBar: AppBar(
            leadingWidth: 52,
            leading: canPop
                ? IconButton(
                    key: const Key('learning-back'),
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                  )
                : const Padding(
                    padding: EdgeInsets.only(left: AppSpacing.md),
                    child: Center(child: AssetraLogo(size: 32)),
                  ),
            titleSpacing: canPop ? 4 : 10,
            title: const Text('Learning Center'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: AtelierPill(
                  label: isLive ? 'Firebase Sync' : 'Studio Academy',
                  icon: isLive
                      ? Icons.cloud_done_outlined
                      : Icons.school_outlined,
                  backgroundColor:
                      isLive ? AppColors.sageTint : AppColors.goldTint,
                  foregroundColor: AppColors.forestDeep,
                  borderColor: AppColors.goldBorder,
                ),
              ),
            ],
          ),
          body: ListView(
            key: const Key('learning-scroll'),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              6,
              AppSpacing.md,
              28,
            ),
            children: [
              // Progress Tracking Card
              AtelierCard(
                key: const Key('learning-progress-card'),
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
                          Icons.school_outlined,
                          size: 16,
                          color: AppColors.goldBright,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'ASSETRA LEARNING ACADEMY',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppColors.goldBright,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ),
                        AtelierPill(
                          key: const Key('learning-percent-pill'),
                          label: '$percent% Complete',
                          backgroundColor:
                              Colors.white.withValues(alpha: 0.14),
                          foregroundColor: AppColors.ivoryCard,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                      child: LinearProgressIndicator(
                        value: widget.repository.progressRatio,
                        minHeight: 8,
                        backgroundColor: Colors.white.withValues(alpha: 0.16),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.goldBright,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    IntrinsicHeight(
                      child: Row(
                        children: [
                          Expanded(
                            child: _ProgressStat(
                              value: '$completed/$total',
                              label: 'Lessons',
                            ),
                          ),
                          const VerticalDivider(
                            color: Color(0x44C69C43),
                            indent: 4,
                            endIndent: 4,
                          ),
                          Expanded(
                            child: _ProgressStat(
                              value: '${widget.repository.completedMinutes}m',
                              label: 'Studied',
                            ),
                          ),
                          const VerticalDivider(
                            color: Color(0x44C69C43),
                            indent: 4,
                            endIndent: 4,
                          ),
                          Expanded(
                            child: _ProgressStat(
                              value: '$badgeCount/$totalBadges',
                              label: 'Badges',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Achievement Badges Section
              AtelierSectionHeader(
                title: 'Achievement Badges',
                subtitle: '$badgeCount of $totalBadges earned',
                trailing: AtelierPill(
                  label: badgeCount == totalBadges ? 'Mastered' : 'In Progress',
                  backgroundColor: badgeCount > 0
                      ? AppColors.goldTint
                      : AppColors.ivoryRecessed,
                  foregroundColor: AppColors.forestDeep,
                  borderColor: AppColors.goldBorder,
                ),
              ),
              AtelierCard(
                key: const Key('learning-badges-section'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Column(
                  children: [
                    for (var i = 0;
                        i < LearningRepository.badges.length;
                        i++) ...[
                      if (i > 0) const Divider(height: 12),
                      _AchievementBadgeRow(
                        badge: LearningRepository.badges[i],
                        icon: _badgeIcon(LearningRepository.badges[i].kind),
                        unlocked: widget.repository.isBadgeUnlocked(
                          LearningRepository.badges[i].id,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Educational Resources & Tutorials Header
              const AtelierSectionHeader(
                title: 'Resources & Tutorials',
                subtitle: 'Guides and hands-on steps to level up studio craft',
              ),

              // Search Bar
              TextField(
                key: const Key('learning-search'),
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search guides, tutorials or topics',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear learning search',
                          onPressed: _searchController.clear,
                          icon: const Icon(Icons.close_rounded, size: 18),
                        ),
                ),
              ),
              const SizedBox(height: 12),

              // Type & Completion Filters
              Wrap(
                key: const Key('learning-filters'),
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final f in _LessonFilter.values)
                    _LessonFilterChip(
                      key: Key(
                        'learning-filter-${f.name}',
                      ),
                      label: f.label,
                      selected: _filter == f,
                      onTap: () => setState(() => _filter = f),
                    ),
                ],
              ),
              const SizedBox(height: 16),

              if (lessons.isEmpty)
                AtelierCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.auto_stories_outlined,
                        size: 38,
                        color: AppColors.forest,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'No matching resources or tutorials',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _filter = _LessonFilter.all);
                        },
                        child: const Text('Show all lessons'),
                      ),
                    ],
                  ),
                )
              else
                for (var i = 0; i < lessons.length; i++) ...[
                  if (i > 0) const SizedBox(height: 14),
                  _LearningItemCard(
                    item: lessons[i],
                    completed: widget.repository.isLessonCompleted(lessons[i].id),
                    checkedStepCount:
                        widget.repository.checkedStepsFor(lessons[i].id).length,
                    onOpen: () => _openLesson(lessons[i]),
                    onToggleComplete: () => _toggleLesson(lessons[i]),
                  ),
                ],
            ],
          ),
        );
      },
    );
  }
}

class _ProgressStat extends StatelessWidget {
  const _ProgressStat({required this.value, required this.label});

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

class _AchievementBadgeRow extends StatelessWidget {
  const _AchievementBadgeRow({
    required this.badge,
    required this.icon,
    required this.unlocked,
  });

  final AchievementBadge badge;
  final IconData icon;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      key: Key('badge-card-${badge.id}'),
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: unlocked ? AppColors.goldTint : AppColors.ivoryRecessed,
            shape: BoxShape.circle,
            border: Border.all(
              color: unlocked ? AppColors.gold : AppColors.hairline,
              width: unlocked ? 1.5 : 1,
            ),
          ),
          child: Icon(
            icon,
            size: 19,
            color: unlocked ? AppColors.forestDeep : AppColors.inkSubtle,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                badge.title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontSize: 14,
                  color: unlocked ? AppColors.forestDeep : AppColors.inkMuted,
                ),
              ),
              Text(
                unlocked ? badge.description : badge.requirementText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        AtelierPill(
          key: Key('badge-status-${badge.id}'),
          label: unlocked ? 'Unlocked' : 'Locked',
          backgroundColor: unlocked ? AppColors.forest : AppColors.ivoryRecessed,
          foregroundColor:
              unlocked ? AppColors.ivoryCard : AppColors.inkSubtle,
          borderColor: unlocked ? AppColors.goldBorder : null,
        ),
      ],
    );
  }
}

class _LessonFilterChip extends StatelessWidget {
  const _LessonFilterChip({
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

class _LearningItemCard extends StatelessWidget {
  const _LearningItemCard({
    required this.item,
    required this.completed,
    required this.checkedStepCount,
    required this.onOpen,
    required this.onToggleComplete,
  });

  final LearningItem item;
  final bool completed;
  final int checkedStepCount;
  final VoidCallback onOpen;
  final VoidCallback onToggleComplete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalSteps = item.steps.length;
    final ratio = totalSteps == 0
        ? (completed ? 1.0 : 0.0)
        : (completed ? 1.0 : checkedStepCount / totalSteps);

    return AtelierCard(
      key: Key('learning-card-${item.id}'),
      padding: EdgeInsets.zero,
      borderColor: completed ? AppColors.goldBorder : AppColors.hairline,
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(AppRadii.card),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Metadata Badges
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  AtelierPill(
                    label: item.type.label,
                    icon: item.type == LessonType.tutorial
                        ? Icons.play_lesson_outlined
                        : Icons.article_outlined,
                    backgroundColor: item.type == LessonType.tutorial
                        ? AppColors.goldTint
                        : AppColors.sageTint,
                    foregroundColor: AppColors.forestDeep,
                    borderColor: AppColors.goldBorder,
                  ),
                  AtelierPill(
                    label: item.category,
                    backgroundColor: AppColors.ivoryRecessed,
                    foregroundColor: AppColors.ink,
                  ),
                  AtelierPill(
                    label: '${item.durationMinutes} min · ${item.difficulty}',
                    backgroundColor: AppColors.ivoryCard,
                    foregroundColor: AppColors.inkMuted,
                    borderColor: AppColors.hairline,
                  ),
                  if (completed)
                    AtelierPill(
                      key: Key('learning-done-pill-${item.id}'),
                      label: 'Completed',
                      icon: Icons.check_circle_outline_rounded,
                      backgroundColor: AppColors.forest,
                      foregroundColor: AppColors.ivoryCard,
                    ),
                ],
              ),
              const SizedBox(height: 12),

              Text(
                item.title,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: AppColors.forestDeep,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                item.summary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 12),

              // Step Progress Bar
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 6,
                        backgroundColor: AppColors.ivoryRecessed,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          completed ? AppColors.forest : AppColors.gold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    completed
                        ? '$totalSteps/$totalSteps steps'
                        : '$checkedStepCount/$totalSteps steps',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.forestDeep,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Card Footer Actions
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TextButton.icon(
                      key: Key('learning-open-${item.id}'),
                      onPressed: onOpen,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: Icon(
                        item.type == LessonType.tutorial
                            ? Icons.checklist_rounded
                            : Icons.menu_book_outlined,
                        size: 16,
                      ),
                      label: Text(
                        item.type == LessonType.tutorial
                            ? 'Start Tutorial'
                            : 'Read Guide',
                      ),
                    ),
                    OutlinedButton.icon(
                      key: Key('learning-toggle-${item.id}'),
                      onPressed: onToggleComplete,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        backgroundColor: completed
                            ? AppColors.sageTint
                            : AppColors.ivoryCard,
                      ),
                      icon: Icon(
                        completed
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        size: 16,
                      ),
                      label: Text(completed ? 'Completed' : 'Mark Done'),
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

class _LessonDetailSheet extends StatelessWidget {
  const _LessonDetailSheet({
    required this.lesson,
    required this.repository,
    required this.onToggleStep,
    required this.onToggleComplete,
  });

  final LearningItem lesson;
  final LearningRepository repository;
  final ValueChanged<int> onToggleStep;
  final VoidCallback onToggleComplete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: repository,
      builder: (context, _) {
        final completed = repository.isLessonCompleted(lesson.id);
        final checkedSteps = repository.checkedStepsFor(lesson.id);

        return SafeArea(
          child: Padding(
            key: const Key('lesson-detail-sheet'),
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                AtelierPill(
                                  label: lesson.type.label,
                                  backgroundColor: AppColors.goldTint,
                                  foregroundColor: AppColors.forestDeep,
                                  borderColor: AppColors.goldBorder,
                                ),
                                AtelierPill(
                                  label:
                                      '${lesson.durationMinutes} min · ${lesson.difficulty}',
                                  backgroundColor: AppColors.sageTint,
                                  foregroundColor: AppColors.forestDeep,
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              lesson.title,
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: AppColors.forestDeep,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(lesson.summary, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 16),

                  // Key Educational Takeaways
                  Text(
                    'Key Takeaways',
                    style: theme.textTheme.titleMedium?.copyWith(fontSize: 14.5),
                  ),
                  const SizedBox(height: 8),
                  AtelierCard(
                    padding: const EdgeInsets.all(14),
                    backgroundColor: AppColors.ivory,
                    shadows: const [],
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < lesson.keyTakeaways.length; i++) ...[
                          if (i > 0) const SizedBox(height: 8),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 3),
                                child: Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 14,
                                  color: AppColors.goldDeep,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  lesson.keyTakeaways[i],
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: AppColors.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Interactive Steps / Checklist
                  Text(
                    lesson.type == LessonType.tutorial
                        ? 'Tutorial Checklist'
                        : 'Guided Checkpoints',
                    style: theme.textTheme.titleMedium?.copyWith(fontSize: 14.5),
                  ),
                  const SizedBox(height: 8),
                  for (var i = 0; i < lesson.steps.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    AtelierCard(
                      padding: EdgeInsets.zero,
                      backgroundColor: checkedSteps.contains(i) || completed
                          ? AppColors.sageTint
                          : AppColors.ivoryCard,
                      shadows: const [],
                      child: CheckboxListTile(
                        key: Key('lesson-step-${lesson.id}-$i'),
                        value: checkedSteps.contains(i) || completed,
                        activeColor: AppColors.forest,
                        onChanged: (_) => onToggleStep(i),
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(
                          'Step ${i + 1}: ${lesson.steps[i]}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.ink,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),

                  FilledButton.icon(
                    key: const Key('lesson-complete-button'),
                    onPressed: onToggleComplete,
                    icon: Icon(
                      completed
                          ? Icons.check_circle_rounded
                          : Icons.workspace_premium_outlined,
                      color: AppColors.goldBright,
                      size: 19,
                    ),
                    label: Text(
                      completed ? 'Completed ✓' : 'Complete & Earn Progress',
                    ),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
