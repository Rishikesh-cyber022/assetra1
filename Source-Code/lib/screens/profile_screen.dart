import 'package:material_ui/material_ui.dart';

import '../models/paint_color.dart';
import '../services/activity_repository.dart';
import '../services/auth_service.dart';
import '../services/learning_repository.dart';
import '../services/notifications_repository.dart';
import '../state/home_state.dart';
import '../theme/app_theme.dart';
import '../widgets/assetra_logo.dart';
import '../widgets/atelier_components.dart';
import 'activity_tracker_screen.dart';
import 'learning_center_screen.dart';
import 'notifications_screen.dart';

/// User profile, studio preferences, Firebase status and sign-out controls.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.state,
    required this.authService,
    required this.onSignOut,
    this.onReplayTour,
    this.learningRepository,
    this.activityRepository,
    this.notificationsRepository,
  });

  final HomeState state;
  final AuthService authService;
  final VoidCallback onSignOut;
  final VoidCallback? onReplayTour;
  final LearningRepository? learningRepository;
  final ActivityRepository? activityRepository;
  final NotificationsRepository? notificationsRepository;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final displayName = state.isGuest
        ? 'Guest Studio'
        : (state.userName ?? state.userEmail ?? 'Assetra Member');
    final displaySubtitle = state.isGuest
        ? 'Local device palette session'
        : (state.userEmail ?? 'Signed in');

    return Scaffold(
      key: const Key('profile-screen'),
      appBar: AppBar(
        leadingWidth: 52,
        leading: const Padding(
          padding: EdgeInsets.only(left: AppSpacing.md),
          child: Center(child: AssetraLogo(size: 32)),
        ),
        titleSpacing: 10,
        title: const Text('Profile'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.md, 6, AppSpacing.md, 24),
        children: [
          AtelierCard(
            padding: const EdgeInsets.all(20),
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
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.goldBright,
                          width: 1.5,
                        ),
                      ),
                      child: const Center(
                        child: AssetraLogo(size: 36, darkSurface: true),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: AppColors.ivoryCard,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            displaySubtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.sageTint,
                            ),
                          ),
                          if (state.userPhone != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              state.userPhone!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.goldBright,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    AtelierPill(
                      label: authService.isFirebaseReady
                          ? 'Firebase Connected'
                          : 'Local Studio Session',
                      icon: authService.isFirebaseReady
                          ? Icons.cloud_done_outlined
                          : Icons.devices_outlined,
                      backgroundColor: Colors.white.withValues(alpha: 0.12),
                      foregroundColor: AppColors.ivoryCard,
                      borderColor: AppColors.goldBright.withValues(alpha: 0.45),
                    ),
                    AtelierPill(
                      label: '${state.paintedRoomCount}/${kRooms.length} Rooms',
                      backgroundColor: AppColors.goldTint,
                      foregroundColor: AppColors.forestDeep,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          const AtelierSectionHeader(
            title: 'Studio Preferences',
            subtitle: 'Defaults applied in your live room visualiser',
          ),
          AtelierCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Default Lighting',
                  style: theme.textTheme.titleMedium?.copyWith(fontSize: 14.5),
                ),
                const SizedBox(height: 10),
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
                const SizedBox(height: 12),
                const Divider(height: 1),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Decorative wall moulding',
                    style: theme.textTheme.titleMedium?.copyWith(fontSize: 15),
                  ),
                  subtitle: Text(
                    'Show architectural panel trim in previews',
                    style: theme.textTheme.bodySmall,
                  ),
                  value: state.showTrim,
                  onChanged: (_) => state.toggleTrim(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          const AtelierSectionHeader(title: 'Account & App'),
          AtelierCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                ListTile(
                  key: const Key('profile-notifications'),
                  leading: const Icon(
                    Icons.notifications_active_outlined,
                    color: AppColors.forest,
                  ),
                  title: const Text('Notifications'),
                  subtitle: const Text(
                    'Asset updates, community requests & alerts',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => NotificationsScreen(
                        state: state,
                        repository: notificationsRepository ??
                            NotificationsRepository(),
                      ),
                    ),
                  ),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  key: const Key('profile-activity-tracker'),
                  leading: const Icon(
                    Icons.insights_rounded,
                    color: AppColors.forest,
                  ),
                  title: const Text('Activity Tracker'),
                  subtitle: const Text(
                    'Contributions, tasks, volunteer hours & history',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ActivityTrackerScreen(
                        state: state,
                        repository:
                            activityRepository ?? ActivityRepository(),
                        learningRepository: learningRepository,
                      ),
                    ),
                  ),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  key: const Key('profile-learning-center'),
                  leading: const Icon(
                    Icons.school_outlined,
                    color: AppColors.forest,
                  ),
                  title: const Text('Learning Center'),
                  subtitle: const Text(
                    'Guides, tutorials & achievement badges',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => LearningCenterScreen(
                        state: state,
                        repository:
                            learningRepository ?? LearningRepository(),
                      ),
                    ),
                  ),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                if (onReplayTour != null) ...[
                  ListTile(
                    leading: const Icon(
                      Icons.auto_stories_outlined,
                      color: AppColors.forest,
                    ),
                    title: const Text('View Welcome Tour'),
                    subtitle: const Text('Revisit the 3-step Assetra guide'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: onReplayTour,
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                ],
                ListTile(
                  key: const Key('profile-sign-out'),
                  leading: const Icon(
                    Icons.logout_rounded,
                    color: AppColors.roseHeart,
                  ),
                  title: Text(
                    state.isSignedIn ? 'Sign Out' : 'Sign In',
                    style: const TextStyle(
                      color: AppColors.roseHeart,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    state.isSignedIn
                        ? 'Return to the Assetra login screen'
                        : 'Sign in with email and password',
                  ),
                  onTap: onSignOut,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
