import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paint_picker/main.dart';
import 'package:paint_picker/models/paint_color.dart';
import 'package:paint_picker/services/auth_service.dart';
import 'package:paint_picker/state/home_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void configurePhoneViewport(WidgetTester tester) {
  // Use a phone-sized viewport so mobile widgets are on screen.
  tester.view.physicalSize = const Size(400, 820);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() => tester.view.resetPhysicalSize());
}

class _FakeAuthBackend implements AuthBackend {
  String? lastResetEmail;
  AuthUserInfo? registeredUser;
  bool failWrongPassword = false;
  bool failEmailInUse = false;
  bool failResetEmail = false;
  AuthUserInfo? _current;

  @override
  bool get isFirebaseReady => true;

  @override
  AuthUserInfo? get currentUser => _current;

  @override
  Future<void> initialize() async {}

  @override
  Future<AuthUserInfo> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (failWrongPassword) {
      throw const AuthFailure('Incorrect email or password. Please try again.');
    }
    _current = AuthUserInfo(email: email.trim());
    return _current!;
  }

  @override
  Future<AuthUserInfo> registerWithEmail({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    if (failEmailInUse) {
      throw const AuthFailure('An account already exists with this email address.');
    }
    _current = AuthUserInfo(
      email: email.trim(),
      name: name.trim(),
      phone: phone.trim(),
    );
    registeredUser = _current;
    return _current!;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    if (failResetEmail) {
      throw const AuthFailure('No account was found for that email address.');
    }
    lastResetEmail = email.trim();
  }

  @override
  Future<void> signOut() async {
    _current = null;
  }
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('PaintPicker shows catalogue and previews a chosen colour',
      (tester) async {
    configurePhoneViewport(tester);
    final state = HomeState();
    await state.load();
    await tester.pumpWidget(PaintPickerApp(state: state, skipIntro: true));
    await tester.pumpAndSettle();

    expect(find.text('Explore colours'), findsOneWidget);
    expect(find.text('Alabaster'), findsOneWidget);
    expect(find.byKey(const Key('assetra-logo-mark')), findsWidgets);

    await tester.tap(find.text('Alabaster'));
    await tester.pumpAndSettle();

    expect(find.text('Wall Preview'), findsOneWidget);
    await tester.drag(
      find.byKey(const Key('preview-scroll')),
      const Offset(0, -900),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save-room-color')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('My Home'));
    await tester.pumpAndSettle();

    expect(find.text('1/6'), findsOneWidget);
    expect(find.textContaining('Alabaster · #F5F1E8'), findsOneWidget);
  });

  testWidgets('custom colours can be created from the dialog', (tester) async {
    configurePhoneViewport(tester);
    final state = HomeState();
    await state.load();
    await tester.pumpWidget(PaintPickerApp(state: state, skipIntro: true));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Create custom colour'));
    await tester.pumpAndSettle();

    expect(find.text('Create a colour'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('custom-color-name')),
      'Sunny Yellow',
    );
    await tester.tap(find.text('Use colour'));
    await tester.pumpAndSettle();

    expect(find.text('Wall Preview'), findsOneWidget);
    expect(state.customColors, hasLength(1));
    expect(state.selectedColor.name, 'Sunny Yellow');
  });

  test('HomeState restores selected colour, room, lighting and trim', () async {
    final state = HomeState();
    await state.load();

    final bedroom = kRooms.firstWhere((r) => r.id == 'bedroom');
    final custom = state.addCustomColor(
      name: 'Botanical Moss',
      hex: '#2F523B',
      finish: 'Satin',
    );
    state.selectRoom(bedroom);
    state.setLighting(Lighting.evening);
    state.toggleTrim();
    state.assignColorToRoom(bedroom, custom);
    state.toggleFavourite(custom.id);

    // Give SharedPreferences async persist microtasks time to complete.
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final reloaded = HomeState();
    await reloaded.load();

    expect(reloaded.selectedColor.hex, '#2F523B');
    expect(reloaded.room.id, 'bedroom');
    expect(reloaded.lighting, Lighting.evening);
    expect(reloaded.showTrim, isFalse);
    expect(reloaded.colorForRoom('bedroom')?.name, 'Botanical Moss');
    expect(reloaded.isFavourite(custom.id), isTrue);
  });

  testWidgets('search, family filter, hex input and compare mode work cleanly',
      (tester) async {
    configurePhoneViewport(tester);
    final state = HomeState();
    await state.load();
    await tester.pumpWidget(PaintPickerApp(state: state, skipIntro: true));
    await tester.pumpAndSettle();

    // Filter by family and search query.
    await tester.tap(find.text('Warm'));
    await tester.pumpAndSettle();
    expect(find.text('Terracotta Glow'), findsOneWidget);
    expect(find.text('Alabaster'), findsNothing);

    await tester.enterText(find.byKey(const Key('explore-search')), '#C97B5D');
    await tester.pumpAndSettle();
    expect(find.text('Terracotta Glow'), findsOneWidget);

    // Select Terracotta Glow -> opens Preview, save it to Living Room.
    await tester.tap(find.text('Terracotta Glow'));
    await tester.pumpAndSettle();

    await tester.drag(
      find.byKey(const Key('preview-scroll')),
      const Offset(0, -900),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save-room-color')));
    await tester.pumpAndSettle();

    // Pick a different colour via CustomColorDialog using hex input (no double #).
    await tester.tap(find.text('Explore'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Create custom colour'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('custom-color-hex')), 'C69C43');
    await tester.enterText(
      find.byKey(const Key('custom-color-name')),
      'Brushed Gold',
    );
    await tester.tap(find.text('Use colour'));
    await tester.pumpAndSettle();

    expect(state.selectedColor.hex, '#C69C43');
    await tester.drag(
      find.byKey(const Key('preview-scroll')),
      const Offset(0, 900),
    );
    await tester.pumpAndSettle();
    expect(find.text('Compare'), findsOneWidget);

    await tester.tap(find.text('Compare'));
    await tester.pumpAndSettle();
    expect(find.text('Comparing'), findsOneWidget);
  });

  testWidgets('Assetra splash, onboarding, login, forgot password and sign out',
      (tester) async {
    configurePhoneViewport(tester);
    final backend = _FakeAuthBackend();
    final authService = AuthService(backend: backend);
    final state = HomeState();
    await state.load();
    await tester.pumpWidget(
      PaintPickerApp(
        state: state,
        authService: authService,
        splashDuration: const Duration(milliseconds: 300),
      ),
    );

    // Splash renders Assetra logo, wordmark and loading bar.
    await tester.pump(const Duration(milliseconds: 140));
    expect(find.byKey(const Key('splash-screen')), findsOneWidget);
    expect(find.byKey(const Key('splash-assetra-logo')), findsOneWidget);
    expect(find.byKey(const Key('splash-loading-bar')), findsOneWidget);
    expect(find.text('ASSETRA'), findsOneWidget);

    // Splash transitions to Onboarding pages on first launch.
    await tester.pump(const Duration(milliseconds: 220));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('onboarding-screen')), findsOneWidget);
    expect(find.text('Explore Shades &\nCustom Mixes'), findsOneWidget);

    await tester.tap(find.byKey(const Key('onboarding-next')));
    await tester.pumpAndSettle();
    expect(find.text('Preview Any Room\nin Every Light'), findsOneWidget);

    await tester.tap(find.byKey(const Key('onboarding-next')));
    await tester.pumpAndSettle();
    expect(find.text('Save Palettes\nRoom by Room'), findsOneWidget);

    await tester.tap(find.byKey(const Key('onboarding-get-started')));
    await tester.pumpAndSettle();

    expect(state.hasSeenOnboarding, isTrue);
    expect(find.byKey(const Key('login-screen')), findsOneWidget);
    expect(find.byKey(const Key('login-assetra-logo')), findsOneWidget);

    // Show/hide password toggle works.
    expect(find.byTooltip('Show password'), findsOneWidget);
    await tester.tap(find.byKey(const Key('login-toggle-password')));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Hide password'), findsOneWidget);

    // Validation blocks empty submit.
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address'), findsOneWidget);

    // Forgot password opens dedicated page and sends reset link via Firebase Auth.
    await tester.enterText(
      find.byKey(const Key('login-email')),
      'studio@assetra.app',
    );
    await tester.tap(find.byKey(const Key('login-forgot-password')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('forgot-password-screen')), findsOneWidget);
    final forgotField = tester.widget<TextFormField>(
      find.byKey(const Key('forgot-email-input')),
    );
    expect(forgotField.controller?.text, 'studio@assetra.app');

    // Error state displays cleanly when reset fails.
    backend.failResetEmail = true;
    await tester.tap(find.byKey(const Key('forgot-submit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('forgot-error-banner')), findsOneWidget);

    // Successful reset displays confirmation and navigates back to Login.
    backend.failResetEmail = false;
    await tester.tap(find.byKey(const Key('forgot-submit')));
    await tester.pumpAndSettle();
    expect(backend.lastResetEmail, 'studio@assetra.app');
    expect(find.byKey(const Key('forgot-success-card')), findsOneWidget);

    await tester.tap(find.byKey(const Key('forgot-back-to-login')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login-screen')), findsOneWidget);

    // Auth failure shows error banner.
    backend.failWrongPassword = true;
    await tester.enterText(find.byKey(const Key('login-password')), 'wrong123');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login-error-banner')), findsOneWidget);

    // Valid login succeeds.
    backend.failWrongPassword = false;
    await tester.enterText(find.byKey(const Key('login-password')), 'forest12');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Explore colours'), findsOneWidget);
    expect(state.isSignedIn, isTrue);
    expect(state.userEmail, 'studio@assetra.app');

    // Navigate to My Home and sign out back to LoginScreen.
    await tester.tap(find.text('My Home'));
    await tester.pumpAndSettle();
    expect(find.text('studio@assetra.app'), findsOneWidget);

    await tester.tap(find.byTooltip('Sign out'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login-screen')), findsOneWidget);
    expect(state.isSignedIn, isFalse);

    // Guest login enters app cleanly.
    await tester.tap(find.byKey(const Key('login-guest')));
    await tester.pumpAndSettle();
    expect(find.text('Explore colours'), findsOneWidget);
    expect(state.isGuest, isTrue);
  });

  testWidgets('onboarding skip and registration page validation + Firebase auth',
      (tester) async {
    configurePhoneViewport(tester);
    final backend = _FakeAuthBackend();
    final authService = AuthService(backend: backend);
    final state = HomeState();
    await state.load();
    await tester.pumpWidget(
      PaintPickerApp(
        state: state,
        authService: authService,
        splashDuration: const Duration(milliseconds: 200),
      ),
    );

    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('onboarding-screen')), findsOneWidget);
    await tester.tap(find.byKey(const Key('onboarding-skip')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login-screen')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('login-to-register')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('login-to-register')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('register-screen')), findsOneWidget);

    // Validation catches missing/invalid fields & mismatched passwords.
    await tester.enterText(find.byKey(const Key('register-name')), 'A');
    await tester.enterText(find.byKey(const Key('register-email')), 'invalid');
    await tester.enterText(find.byKey(const Key('register-phone')), '123');
    await tester.enterText(
      find.byKey(const Key('register-password')),
      'secret1',
    );
    await tester.enterText(
      find.byKey(const Key('register-confirm-password')),
      'secret2',
    );
    await tester.drag(
      find.byKey(const Key('register-scroll')),
      const Offset(0, -400),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('register-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Enter your full name'), findsOneWidget);
    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Enter a valid phone number'), findsOneWidget);
    expect(find.text('Passwords do not match'), findsOneWidget);

    // Show/hide confirm password toggle works.
    await tester.tap(find.byKey(const Key('register-toggle-confirm')));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Hide confirm password'), findsOneWidget);

    // Fix fields and test email-already-in-use error banner.
    backend.failEmailInUse = true;
    await tester.drag(
      find.byKey(const Key('register-scroll')),
      const Offset(0, 400),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('register-name')),
      'Rishikesh Kumar',
    );
    await tester.enterText(
      find.byKey(const Key('register-email')),
      'rishi@assetra.app',
    );
    await tester.enterText(
      find.byKey(const Key('register-phone')),
      '+91 98765 43210',
    );
    await tester.enterText(
      find.byKey(const Key('register-confirm-password')),
      'secret1',
    );
    await tester.drag(
      find.byKey(const Key('register-scroll')),
      const Offset(0, -400),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('register-submit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('register-error-banner')), findsOneWidget);

    // Successful registration enters app and shows user's name in My Home.
    backend.failEmailInUse = false;
    await tester.tap(find.byKey(const Key('register-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Explore colours'), findsOneWidget);
    expect(state.isSignedIn, isTrue);
    expect(state.userName, 'Rishikesh Kumar');
    expect(state.userPhone, '+91 98765 43210');
    expect(backend.registeredUser?.name, 'Rishikesh Kumar');

    await tester.tap(find.text('My Home'));
    await tester.pumpAndSettle();
    expect(find.text('Rishikesh Kumar'), findsOneWidget);
  });
}
