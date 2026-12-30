import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paint_picker/main.dart';
import 'package:paint_picker/models/paint_color.dart';
import 'package:paint_picker/state/home_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void configurePhoneViewport(WidgetTester tester) {
  // Use a phone-sized viewport so mobile widgets are on screen.
  tester.view.physicalSize = const Size(400, 820);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() => tester.view.resetPhysicalSize());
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

  testWidgets('Assetra splash screen and login flow enter and sign out of app',
      (tester) async {
    configurePhoneViewport(tester);
    final state = HomeState();
    await state.load();
    await tester.pumpWidget(
      PaintPickerApp(
        state: state,
        splashDuration: const Duration(milliseconds: 300),
      ),
    );

    // Advance slightly so staggered splash logo, wordmark and loading bar render.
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
    expect(find.byKey(const Key('onboarding-art-palette')), findsOneWidget);

    await tester.tap(find.byKey(const Key('onboarding-next')));
    await tester.pumpAndSettle();
    expect(find.text('Preview Any Room\nin Every Light'), findsOneWidget);
    expect(find.byKey(const Key('onboarding-art-preview')), findsOneWidget);

    await tester.tap(find.byKey(const Key('onboarding-next')));
    await tester.pumpAndSettle();
    expect(find.text('Save Palettes\nRoom by Room'), findsOneWidget);
    expect(find.byKey(const Key('onboarding-art-home')), findsOneWidget);

    await tester.tap(find.byKey(const Key('onboarding-get-started')));
    await tester.pumpAndSettle();

    expect(state.hasSeenOnboarding, isTrue);
    expect(find.byKey(const Key('login-screen')), findsOneWidget);
    expect(find.byKey(const Key('login-assetra-logo')), findsOneWidget);

    // Validation blocks empty submit.
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address'), findsOneWidget);

    // Sign in with valid email and password.
    await tester.enterText(
      find.byKey(const Key('login-email')),
      'studio@assetra.app',
    );
    await tester.enterText(find.byKey(const Key('login-password')), 'forest12');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Explore colours'), findsOneWidget);
    expect(state.isSignedIn, isTrue);
    expect(state.userEmail, 'studio@assetra.app');

    // Navigate to My Home and sign out back to LoginScreen (not onboarding).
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

  testWidgets('onboarding skip navigates straight to login', (tester) async {
    configurePhoneViewport(tester);
    final state = HomeState();
    await state.load();
    await tester.pumpWidget(
      PaintPickerApp(
        state: state,
        splashDuration: const Duration(milliseconds: 200),
      ),
    );

    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('onboarding-screen')), findsOneWidget);
    await tester.tap(find.byKey(const Key('onboarding-skip')));
    await tester.pumpAndSettle();

    expect(state.hasSeenOnboarding, isTrue);
    expect(find.byKey(const Key('login-screen')), findsOneWidget);
  });
}
