import 'package:material_ui/material_ui.dart';

import 'screens/explore_screen.dart';
import 'screens/login_screen.dart';
import 'screens/my_home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/preview_screen.dart';
import 'screens/splash_screen.dart';
import 'services/auth_service.dart';
import 'state/home_state.dart';
import 'theme/app_theme.dart';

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
    this.skipIntro = false,
    this.splashDuration = const Duration(milliseconds: 1800),
  }) : authService = authService ?? AuthService();

  final HomeState state;
  final AuthService authService;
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

  void _openPreview() => setState(() => _index = 1);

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
              onSelectTab: (index) => setState(() => _index = index),
              onOpenPreview: _openPreview,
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
    required this.onSelectTab,
    required this.onOpenPreview,
    required this.onSignOut,
  });

  final int index;
  final HomeState state;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onOpenPreview;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: index,
        children: [
          ExploreScreen(
            state: state,
            onOpenPreview: onOpenPreview,
          ),
          PreviewScreen(state: state),
          MyHomeScreen(
            state: state,
            onOpenPreview: onOpenPreview,
            onSignOut: onSignOut,
          ),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.ivoryCard,
          border: Border(
            top: BorderSide(color: AppColors.hairline, width: 1),
          ),
          boxShadow: [
            BoxShadow(
              color: Color(0x0A173326),
              blurRadius: 16,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: onSelectTab,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.palette_outlined),
              selectedIcon: Icon(Icons.palette_rounded),
              label: 'Explore',
            ),
            NavigationDestination(
              icon: Icon(Icons.weekend_outlined),
              selectedIcon: Icon(Icons.weekend_rounded),
              label: 'Preview',
            ),
            NavigationDestination(
              icon: Icon(Icons.favorite_border_rounded),
              selectedIcon: Icon(Icons.favorite_rounded),
              label: 'My Home',
            ),
          ],
        ),
      ),
    );
  }
}
