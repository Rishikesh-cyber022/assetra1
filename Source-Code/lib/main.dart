import 'package:material_ui/material_ui.dart';

import 'screens/add_color_screen.dart';
import 'screens/asset_form_screen.dart';
import 'screens/asset_listing_screen.dart';
import 'screens/community_screen.dart';
import 'screens/explore_screen.dart';
import 'screens/login_screen.dart';
import 'screens/my_home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/preview_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/splash_screen.dart';
import 'services/activity_repository.dart';
import 'services/asset_repository.dart';
import 'services/auth_service.dart';
import 'services/learning_repository.dart';
import 'services/members_repository.dart';
import 'services/needs_repository.dart';
import 'services/notifications_repository.dart';
import 'state/home_state.dart';
import 'theme/app_theme.dart';
import 'widgets/assetra_bottom_nav.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final authService = AuthService();
  await authService.initialize();
  final state = HomeState();
  await state.load();
  final firebaseUser = authService.currentUser;
  if (firebaseUser != null && !state.isSignedIn) {
    state.signIn(
      firebaseUser.email,
      name: firebaseUser.name,
      phone: firebaseUser.phone,
    );
  }
  runApp(PaintPickerApp(state: state, authService: authService));
}

class PaintPickerApp extends StatefulWidget {
  PaintPickerApp({
    super.key,
    required this.state,
    AuthService? authService,
    AssetRepository? assetRepository,
    NeedsRepository? needsRepository,
    MembersRepository? membersRepository,
    LearningRepository? learningRepository,
    ActivityRepository? activityRepository,
    NotificationsRepository? notificationsRepository,
    this.skipIntro = false,
    this.splashDuration = const Duration(milliseconds: 1800),
  })  : authService = authService ?? AuthService(),
        assetRepository = assetRepository ?? AssetRepository(),
        needsRepository = needsRepository ?? NeedsRepository(),
        membersRepository = membersRepository ?? MembersRepository(),
        learningRepository = learningRepository ?? LearningRepository(),
        activityRepository = activityRepository ?? ActivityRepository(),
        notificationsRepository =
            notificationsRepository ?? NotificationsRepository();

  final HomeState state;
  final AuthService authService;
  final AssetRepository assetRepository;
  final NeedsRepository needsRepository;
  final MembersRepository membersRepository;
  final LearningRepository learningRepository;
  final ActivityRepository activityRepository;
  final NotificationsRepository notificationsRepository;
  final bool skipIntro;
  final Duration splashDuration;

  @override
  State<PaintPickerApp> createState() => _PaintPickerAppState();
}

class _PaintPickerAppState extends State<PaintPickerApp> {
  int _index = 0;
  late bool _showSplash;
  late bool _wasSignedIn;

  @override
  void initState() {
    super.initState();
    _showSplash = !widget.skipIntro;
    _wasSignedIn = widget.state.isSignedIn;
    widget.state.addListener(_handleAuthReset);
  }

  void _handleAuthReset() {
    if (_wasSignedIn && !widget.state.isSignedIn) {
      _index = 0;
    }
    _wasSignedIn = widget.state.isSignedIn;
  }

  @override
  void dispose() {
    widget.state.removeListener(_handleAuthReset);
    super.dispose();
  }

  void _openPreview(BuildContext navContext) {
    Navigator.of(navContext).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 280),
        reverseTransitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (_, _, _) => PreviewScreen(state: widget.state),
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.04, 0),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  void _replayTour(BuildContext navContext) {
    Navigator.of(navContext).push(
      MaterialPageRoute<void>(
        builder: (tourContext) => OnboardingScreen(
          onComplete: () => Navigator.of(tourContext).pop(),
        ),
      ),
    );
  }

  void _openAssetListing(BuildContext navContext) {
    Navigator.of(navContext).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 280),
        reverseTransitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (routeContext, _, _) => AssetListingScreen(
          state: widget.state,
          repository: widget.assetRepository,
          onOpenPreview: () => _openPreview(routeContext),
        ),
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.04, 0),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  void _openAssetForm(BuildContext navContext) {
    Navigator.of(navContext).push(
      MaterialPageRoute<void>(
        builder: (_) => AssetFormScreen(
          state: widget.state,
          repository: widget.assetRepository,
        ),
      ),
    );
  }

  Future<void> _signOut() async {
    await widget.authService.signOut();
    widget.state.signOut();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Assetra',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: AnimatedBuilder(
        animation: widget.state,
        builder: (context, _) {
          Widget body;
          if (_showSplash) {
            body = SplashScreen(
              key: const ValueKey('splash'),
              duration: widget.splashDuration,
              onFinished: () => setState(() => _showSplash = false),
            );
          } else if (!widget.skipIntro && !widget.state.hasSeenOnboarding) {
            body = OnboardingScreen(
              key: const ValueKey('onboarding'),
              onComplete: widget.state.completeOnboarding,
            );
          } else if (!widget.skipIntro && !widget.state.isSignedIn) {
            body = LoginScreen(
              key: const ValueKey('login'),
              state: widget.state,
              authService: widget.authService,
            );
          } else {
            body = _MainShell(
              key: const ValueKey('main-shell'),
              index: _index,
              state: widget.state,
              authService: widget.authService,
              assetRepository: widget.assetRepository,
              needsRepository: widget.needsRepository,
              membersRepository: widget.membersRepository,
              learningRepository: widget.learningRepository,
              activityRepository: widget.activityRepository,
              notificationsRepository: widget.notificationsRepository,
              onSelectTab: (index) => setState(() => _index = index),
              onOpenPreview: () => _openPreview(context),
              onOpenAssets: () => _openAssetListing(context),
              onOpenAssetForm: () => _openAssetForm(context),
              onReplayTour: () => _replayTour(context),
              onSignOut: _signOut,
            );
          }

          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: body,
          );
        },
      ),
    );
  }
}

class _MainShell extends StatelessWidget {
  const _MainShell({
    super.key,
    required this.index,
    required this.state,
    required this.authService,
    required this.assetRepository,
    required this.needsRepository,
    required this.membersRepository,
    required this.learningRepository,
    required this.activityRepository,
    required this.notificationsRepository,
    required this.onSelectTab,
    required this.onOpenPreview,
    required this.onOpenAssets,
    required this.onOpenAssetForm,
    required this.onReplayTour,
    required this.onSignOut,
  });

  final int index;
  final HomeState state;
  final AuthService authService;
  final AssetRepository assetRepository;
  final NeedsRepository needsRepository;
  final MembersRepository membersRepository;
  final LearningRepository learningRepository;
  final ActivityRepository activityRepository;
  final NotificationsRepository notificationsRepository;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onOpenPreview;
  final VoidCallback onOpenAssets;
  final VoidCallback onOpenAssetForm;
  final VoidCallback onReplayTour;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SmoothTabStack(
        index: index,
        children: [
          MyHomeScreen(
            state: state,
            activityRepository: activityRepository,
            learningRepository: learningRepository,
            notificationsRepository: notificationsRepository,
            onOpenPreview: onOpenPreview,
            onOpenAssets: onOpenAssets,
            onOpenProfile: () => onSelectTab(4),
            onSignOut: onSignOut,
          ),
          ExploreScreen(
            state: state,
            onOpenPreview: onOpenPreview,
            onOpenAssets: onOpenAssets,
          ),
          AddColorScreen(
            state: state,
            onOpenPreview: onOpenPreview,
            onOpenAssetForm: onOpenAssetForm,
          ),
          CommunityScreen(
            state: state,
            repository: assetRepository,
            needsRepository: needsRepository,
            membersRepository: membersRepository,
            learningRepository: learningRepository,
            onOpenPreview: onOpenPreview,
          ),
          ProfileScreen(
            state: state,
            authService: authService,
            learningRepository: learningRepository,
            activityRepository: activityRepository,
            notificationsRepository: notificationsRepository,
            onSignOut: onSignOut,
            onReplayTour: onReplayTour,
          ),
        ],
      ),
      bottomNavigationBar: AssetraBottomNavBar(
        selectedIndex: index,
        onSelected: onSelectTab,
      ),
    );
  }
}
