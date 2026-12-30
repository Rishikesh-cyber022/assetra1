import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paint_picker/data/paint_catalog.dart';
import 'package:paint_picker/main.dart';
import 'package:paint_picker/models/activity_record.dart';
import 'package:paint_picker/models/app_notification.dart';
import 'package:paint_picker/models/asset_item.dart';
import 'package:paint_picker/models/community_member.dart';
import 'package:paint_picker/models/community_need.dart';
import 'package:paint_picker/models/paint_color.dart';
import 'package:paint_picker/screens/asset_form_screen.dart';
import 'package:paint_picker/services/activity_repository.dart';
import 'package:paint_picker/services/asset_repository.dart';
import 'package:paint_picker/services/auth_service.dart';
import 'package:paint_picker/services/learning_repository.dart';
import 'package:paint_picker/services/members_repository.dart';
import 'package:paint_picker/services/needs_repository.dart';
import 'package:paint_picker/services/notifications_repository.dart';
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

class _FakeNeedsBackend implements NeedsBackend {
  _FakeNeedsBackend([List<CommunityNeed>? initial])
      : needs = List<CommunityNeed>.from(initial ?? const []);

  final List<CommunityNeed> needs;
  CommunityNeed? lastSavedNeed;
  NeedStatus? lastUpdatedStatus;
  String? lastUpdatedId;

  @override
  bool get isFirestoreConnected => true;

  @override
  Stream<List<CommunityNeed>> watchNeeds() => Stream<List<CommunityNeed>>.value(
        List<CommunityNeed>.unmodifiable(needs),
      );

  @override
  Future<void> saveNeed(CommunityNeed need) async {
    lastSavedNeed = need;
    needs.removeWhere((item) => item.id == need.id);
    needs.insert(0, need);
  }

  @override
  Future<void> updateNeedStatus(String id, NeedStatus status) async {
    lastUpdatedId = id;
    lastUpdatedStatus = status;
    final idx = needs.indexWhere((item) => item.id == id);
    if (idx != -1) {
      needs[idx] = needs[idx].copyWith(status: status);
    }
  }
}

class _FakeMembersBackend implements MembersBackend {
  _FakeMembersBackend([List<CommunityMember>? initial])
      : members = List<CommunityMember>.from(initial ?? const []);

  final List<CommunityMember> members;
  CommunityMember? lastSavedMember;

  @override
  bool get isFirestoreConnected => true;

  @override
  Stream<List<CommunityMember>> watchMembers() =>
      Stream<List<CommunityMember>>.value(
        List<CommunityMember>.unmodifiable(members),
      );

  @override
  Future<void> saveMember(CommunityMember member) async {
    lastSavedMember = member;
    members.removeWhere((item) => item.id == member.id);
    members.insert(0, member);
  }
}

class _FakeLearningBackend implements LearningBackend {
  Set<String> savedIds = <String>{};

  @override
  bool get isFirestoreConnected => true;

  @override
  Future<Set<String>> loadCompletedIds() async => Set<String>.from(savedIds);

  @override
  Future<void> saveCompletedIds(Set<String> ids) async {
    savedIds = Set<String>.from(ids);
  }
}

class _FakeActivityBackend implements ActivityBackend {
  _FakeActivityBackend([List<TrackerEntry>? initial])
      : entries = List<TrackerEntry>.from(initial ?? const []);

  final List<TrackerEntry> entries;
  TrackerEntry? lastSavedEntry;

  @override
  bool get isFirestoreConnected => true;

  @override
  Stream<List<TrackerEntry>> watchEntries() =>
      Stream<List<TrackerEntry>>.value(
        List<TrackerEntry>.unmodifiable(entries),
      );

  @override
  Future<void> saveEntry(TrackerEntry entry) async {
    lastSavedEntry = entry;
    entries.removeWhere((item) => item.id == entry.id);
    entries.insert(0, entry);
  }
}

class _FakeNotificationsBackend implements NotificationsBackend {
  _FakeNotificationsBackend([List<AppNotification>? initial])
      : items = List<AppNotification>.from(initial ?? const []);

  final List<AppNotification> items;
  final Map<String, bool> savedReadStates = <String, bool>{};
  List<String> lastMarkAllIds = <String>[];

  @override
  bool get isFirestoreConnected => true;

  @override
  Stream<List<AppNotification>> watchNotifications() =>
      Stream<List<AppNotification>>.value(
        List<AppNotification>.unmodifiable(items),
      );

  @override
  Future<void> saveReadState(String id, bool isRead) async {
    savedReadStates[id] = isRead;
    final idx = items.indexWhere((e) => e.id == id);
    if (idx != -1) {
      items[idx] = items[idx].copyWith(isRead: isRead);
    }
  }

  @override
  Future<void> markAllRead(List<String> ids) async {
    lastMarkAllIds = List<String>.from(ids);
    for (var i = 0; i < items.length; i++) {
      if (ids.contains(items[i].id)) {
        items[i] = items[i].copyWith(isRead: true);
      }
    }
  }
}

class _FakeAssetBackend implements AssetBackend {
  _FakeAssetBackend(this.items);

  final List<AssetItem> items;
  AssetItem? createdItem;
  AssetItem? updatedItem;
  final List<String> deletedIds = [];
  int uploadedImageCount = 0;

  @override
  bool get isFirestoreConnected => true;

  @override
  Stream<List<AssetItem>> watchAssets() => Stream<List<AssetItem>>.value(items);

  @override
  Future<List<AssetItem>> fetchAssets() async => items;

  @override
  Future<void> createAsset(AssetItem item) async {
    createdItem = item;
    items.insert(0, item);
  }

  @override
  Future<void> updateAsset(AssetItem item) async {
    updatedItem = item;
    final idx = items.indexWhere((e) => e.id == item.id);
    if (idx != -1) items[idx] = item;
  }

  @override
  Future<void> deleteAsset(String id) async {
    deletedIds.add(id);
    items.removeWhere((e) => e.id == id);
  }

  @override
  Future<String> uploadAssetImage(XFile file, {required String assetId}) async {
    uploadedImageCount++;
    return 'https://firebasestorage.example.com/assets/$assetId/${file.name}';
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

    // Lands on Home tab inside 5-tab navigation bar.
    expect(find.byKey(const Key('assetra-bottom-nav')), findsOneWidget);
    expect(find.text('My Home'), findsOneWidget);

    await tester.tap(find.byKey(const Key('nav-tab-explore')));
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

    await tester.tap(find.byKey(const Key('preview-back')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('nav-tab-home')));
    await tester.pumpAndSettle();

    expect(find.text('1/6'), findsOneWidget);
    await tester.drag(
      find.byKey(const Key('home-scroll')),
      const Offset(0, -600),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Alabaster · #F5F1E8'), findsOneWidget);
  });

  testWidgets('custom colours can be created from the dialog', (tester) async {
    configurePhoneViewport(tester);
    final state = HomeState();
    await state.load();
    await tester.pumpWidget(PaintPickerApp(state: state, skipIntro: true));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('nav-tab-explore')));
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

    await tester.tap(find.byKey(const Key('nav-tab-explore')));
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

    await tester.tap(find.byKey(const Key('preview-back')));
    await tester.pumpAndSettle();

    // Pick a different colour via CustomColorDialog using hex input (no double #).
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
    expect(find.text('Compare'), findsOneWidget);

    await tester.tap(find.text('Compare'));
    await tester.pumpAndSettle();
    expect(find.text('Comparing'), findsOneWidget);
  });

  testWidgets('5-tab bottom navigation transitions smoothly across all screens',
      (tester) async {
    configurePhoneViewport(tester);
    final state = HomeState();
    await state.load();
    await tester.pumpWidget(PaintPickerApp(state: state, skipIntro: true));
    await tester.pumpAndSettle();

    // 1. Home tab
    expect(find.byKey(const Key('nav-tab-home')), findsOneWidget);
    expect(find.byKey(const Key('nav-tab-explore')), findsOneWidget);
    expect(find.byKey(const Key('nav-tab-add')), findsOneWidget);
    expect(find.byKey(const Key('nav-tab-community')), findsOneWidget);
    expect(find.byKey(const Key('nav-tab-profile')), findsOneWidget);
    expect(find.text('My Home'), findsOneWidget);

    // 2. Explore tab
    await tester.tap(find.byKey(const Key('nav-tab-explore')));
    await tester.pumpAndSettle();
    expect(find.text('Explore colours'), findsOneWidget);

    // 3. Add tab (mix a shade inline and preview it)
    await tester.tap(find.byKey(const Key('nav-tab-add')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('add-color-screen')), findsOneWidget);
    expect(find.text('Mix a Shade'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('add-color-name')),
      'Forest Velvet',
    );
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-color-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Wall Preview'), findsOneWidget);
    expect(state.selectedColor.name, 'Forest Velvet');

    await tester.tap(find.byKey(const Key('preview-back')));
    await tester.pumpAndSettle();

    // 4. Community tab
    await tester.tap(find.byKey(const Key('nav-tab-community')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('community-screen')), findsOneWidget);
    expect(find.text('Community Lookbook'), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const Key('community-try-botanical-study')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('community-try-botanical-study')));
    await tester.pumpAndSettle();
    expect(find.text('Wall Preview'), findsOneWidget);
    expect(state.selectedColor.id, 'deep-teal');
    expect(state.room.id, 'office');

    await tester.tap(find.byKey(const Key('preview-back')));
    await tester.pumpAndSettle();

    // 5. Profile tab
    await tester.tap(find.byKey(const Key('nav-tab-profile')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile-screen')), findsOneWidget);
    expect(find.text('Studio Preferences'), findsOneWidget);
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

    // Valid login succeeds and opens Home tab.
    backend.failWrongPassword = false;
    await tester.enterText(find.byKey(const Key('login-password')), 'forest12');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    expect(find.text('My Home'), findsOneWidget);
    expect(state.isSignedIn, isTrue);
    expect(state.userEmail, 'studio@assetra.app');
    expect(find.text('studio@assetra.app'), findsOneWidget);

    // Navigate to Profile tab and sign out back to LoginScreen.
    await tester.tap(find.byKey(const Key('nav-tab-profile')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('profile-sign-out')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-sign-out')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login-screen')), findsOneWidget);
    expect(state.isSignedIn, isFalse);

    // Guest login enters app cleanly.
    await tester.tap(find.byKey(const Key('login-guest')));
    await tester.pumpAndSettle();
    expect(find.text('My Home'), findsOneWidget);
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

    // Successful registration enters app and shows user's name in Home & Profile.
    backend.failEmailInUse = false;
    await tester.tap(find.byKey(const Key('register-submit')));
    await tester.pumpAndSettle();

    expect(find.text('My Home'), findsOneWidget);
    expect(state.isSignedIn, isTrue);
    expect(state.userName, 'Rishikesh Kumar');
    expect(state.userPhone, '+91 98765 43210');
    expect(backend.registeredUser?.name, 'Rishikesh Kumar');
    expect(find.text('Rishikesh Kumar'), findsOneWidget);
    expect(find.text('Hello, Rishikesh'), findsOneWidget);
  });

  testWidgets(
      'Home dashboard displays welcome, stats, activities, search, notifications and profile shortcut',
      (tester) async {
    configurePhoneViewport(tester);
    final state = HomeState();
    await state.load();
    state.signIn('ananya@assetra.app', name: 'Ananya Rao');
    final teal = kPaintCatalog.firstWhere((c) => c.id == 'deep-teal');
    state.assignColorToRoom(kRooms.first, teal);

    await tester.pumpWidget(PaintPickerApp(state: state, skipIntro: true));
    await tester.pumpAndSettle();

    // Welcome banner & Asset Statistics
    expect(find.text('Hello, Ananya'), findsOneWidget);
    expect(find.text('Asset Statistics'), findsOneWidget);
    expect(find.text('Avg. Room LRV'), findsOneWidget);
    expect(find.text('Shade Library'), findsOneWidget);
    expect(find.text('13%'), findsOneWidget);

    // Recent Activities & Search filtering
    await tester.drag(
      find.byKey(const Key('home-scroll')),
      const Offset(0, -450),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-activities-card')), findsOneWidget);
    expect(find.text('Painted Living Room with Deep Teal'), findsOneWidget);

    await tester.drag(
      find.byKey(const Key('home-scroll')),
      const Offset(0, 450),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('home-search')), 'Bedroom');
    await tester.pumpAndSettle();
    expect(find.text('Bedroom'), findsOneWidget);
    expect(find.text('Kitchen'), findsNothing);

    await tester.tap(find.byTooltip('Clear dashboard search'));
    await tester.pumpAndSettle();

    // Notifications bottom sheet clears unread indicator
    expect(find.byKey(const Key('home-unread-dot')), findsOneWidget);
    await tester.tap(find.byKey(const Key('home-notifications')));
    await tester.pumpAndSettle();
    expect(find.text('Studio Notifications'), findsOneWidget);
    expect(state.unreadNotifications, 0);

    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-unread-dot')), findsNothing);

    // Profile icon jumps to Profile tab
    await tester.tap(find.byKey(const Key('home-profile-icon')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile-screen')), findsOneWidget);
    expect(find.text('Ananya Rao'), findsOneWidget);
  });

  testWidgets('Explore page renders asset categories, finish filters and search',
      (tester) async {
    configurePhoneViewport(tester);
    final state = HomeState();
    await state.load();
    await tester.pumpWidget(PaintPickerApp(state: state, skipIntro: true));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('nav-tab-explore')));
    await tester.pumpAndSettle();

    // Asset Categories section and cards render cleanly
    expect(find.text('Asset Categories'), findsOneWidget);
    expect(find.byKey(const Key('explore-category-all')), findsOneWidget);
    expect(find.byKey(const Key('explore-category-neutrals')), findsOneWidget);
    expect(find.byKey(const Key('explore-category-warm')), findsOneWidget);
    expect(find.text('25 shades available'), findsOneWidget);

    // Filter by Neutrals category + Eggshell finish
    await tester.tap(find.byKey(const Key('explore-category-neutrals')));
    await tester.pumpAndSettle();
    expect(find.text('6 shades available'), findsOneWidget);

    await tester.tap(find.byKey(const Key('explore-finish-eggshell')));
    await tester.pumpAndSettle();
    expect(find.text('3 shades available'), findsOneWidget);
    expect(find.text('Warm Linen'), findsOneWidget);
    expect(find.text('Alabaster'), findsNothing);

    // Reset restores all 25 shades
    await tester.tap(find.byKey(const Key('explore-reset')));
    await tester.pumpAndSettle();
    expect(find.text('25 shades available'), findsOneWidget);
  });

  testWidgets(
      'Asset listing page displays Firebase assets, search, filters and sorting',
      (tester) async {
    configurePhoneViewport(tester);
    final state = HomeState();
    await state.load();
    final repo = AssetRepository(
      backend: _FakeAssetBackend([
        const AssetItem(
          id: 'fb-forest',
          name: 'Botanical Forest',
          family: 'Bold',
          hex: '#1F4534',
          finish: 'Matte',
          lrv: 9,
          price: 72,
          roomId: 'living',
          isFeatured: true,
        ),
        const AssetItem(
          id: 'fb-ivory',
          name: 'Ivory Silk',
          family: 'Neutrals',
          hex: '#FAF6EE',
          finish: 'Eggshell',
          lrv: 92,
          price: 44,
          roomId: 'bedroom',
          isFeatured: false,
        ),
        const AssetItem(
          id: 'fb-gold',
          name: 'Champagne Gold',
          family: 'Warm',
          hex: '#C69C43',
          finish: 'Satin',
          lrv: 48,
          price: 68,
          roomId: 'office',
          isFeatured: true,
        ),
      ]),
    );

    await tester.pumpWidget(
      PaintPickerApp(
        state: state,
        assetRepository: repo,
        skipIntro: true,
      ),
    );
    await tester.pumpAndSettle();

    // Open Asset Listing from Home dashboard View All
    await tester.tap(find.byKey(const Key('home-view-assets')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('asset-listing-screen')), findsOneWidget);
    expect(find.text('Firebase Live'), findsOneWidget);
    expect(find.text('3 assets'), findsOneWidget);
    expect(find.text('Botanical Forest'), findsOneWidget);
    expect(find.text('Champagne Gold'), findsOneWidget);

    // Search filters Firebase assets live
    await tester.enterText(find.byKey(const Key('assets-search')), 'Champagne');
    await tester.pumpAndSettle();
    expect(find.text('1 asset'), findsOneWidget);
    expect(find.text('Champagne Gold'), findsOneWidget);
    expect(find.text('Botanical Forest'), findsNothing);

    await tester.tap(find.byTooltip('Clear asset search'));
    await tester.pumpAndSettle();

    // Category filter works
    await tester.tap(find.byKey(const Key('assets-category-featured')));
    await tester.pumpAndSettle();
    expect(find.text('2 assets'), findsOneWidget);
    expect(find.text('Ivory Silk'), findsNothing);

    await tester.tap(find.byKey(const Key('assets-category-all')));
    await tester.pumpAndSettle();

    // Finish filter works
    await tester.tap(find.byKey(const Key('assets-finish-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eggshell'));
    await tester.pumpAndSettle();
    expect(find.text('1 asset'), findsOneWidget);
    expect(find.text('Ivory Silk'), findsOneWidget);

    await tester.tap(find.byKey(const Key('assets-finish-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All Finishes'));
    await tester.pumpAndSettle();

    // Sorting by Price (Low-High) puts Ivory Silk ($44) first
    await tester.tap(find.byKey(const Key('assets-sort-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Price (Low-High)'));
    await tester.pumpAndSettle();
    final ivoryTop = tester.getTopLeft(find.byKey(const Key('asset-card-fb-ivory'))).dy;
    final goldTop = tester.getTopLeft(find.byKey(const Key('asset-card-fb-gold'))).dy;
    expect(ivoryTop, lessThan(goldTop));

    // Preview button opens Wall Preview with the selected asset
    await tester.tap(find.byKey(const Key('asset-preview-fb-ivory')));
    await tester.pumpAndSettle();
    expect(find.text('Wall Preview'), findsOneWidget);
    expect(state.selectedColor.name, 'Ivory Silk');
    expect(state.room.id, 'bedroom');
  });

  testWidgets(
      'Asset details page shows images, location, availability, owner and supports edit and delete',
      (tester) async {
    configurePhoneViewport(tester);
    final state = HomeState();
    await state.load();
    final backend = _FakeAssetBackend([
      const AssetItem(
        id: 'asset-emerald',
        name: 'Emerald Sanctuary',
        family: 'Bold',
        hex: '#1F4534',
        finish: 'Matte',
        lrv: 11,
        price: 74,
        roomId: 'living',
        description: 'Rich deep botanical paint for living spaces.',
        location: 'Indiranagar Studio · Bengaluru',
        availability: 'Available',
        ownerName: 'Rishikesh Studio',
        ownerEmail: 'rishi@assetra.app',
        ownerPhone: '+91 98765 43210',
        isFeatured: true,
      ),
      const AssetItem(
        id: 'asset-sage',
        name: 'Morning Sage',
        family: 'Cool',
        hex: '#8FA693',
        finish: 'Eggshell',
        lrv: 54,
        price: 52,
        roomId: 'bedroom',
        isFeatured: false,
      ),
    ]);
    final repo = AssetRepository(backend: backend);

    await tester.pumpWidget(
      PaintPickerApp(
        state: state,
        assetRepository: repo,
        skipIntro: true,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('home-view-assets')));
    await tester.pumpAndSettle();

    // Open Asset Details by tapping the card
    await tester.tap(find.byKey(const Key('asset-card-asset-emerald')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('asset-details-screen')), findsOneWidget);
    expect(find.byKey(const Key('asset-details-gallery')), findsOneWidget);
    expect(find.byKey(const Key('asset-details-name')), findsOneWidget);
    expect(
      find.text('Rich deep botanical paint for living spaces.'),
      findsOneWidget,
    );

    await tester.drag(
      find.byKey(const Key('asset-details-scroll')),
      const Offset(0, -450),
    );
    await tester.pumpAndSettle();

    expect(find.text('Indiranagar Studio · Bengaluru'), findsOneWidget);
    expect(find.text('Rishikesh Studio'), findsOneWidget);
    expect(find.text('rishi@assetra.app'), findsOneWidget);
    expect(find.text('+91 98765 43210'), findsOneWidget);

    // Edit asset details via unified AssetFormScreen
    await tester.tap(find.byKey(const Key('asset-details-edit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('asset-form-screen')), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('asset-form-name')),
      'Royal Emerald',
    );
    await tester.enterText(
      find.byKey(const Key('asset-form-location')),
      'MG Road Showroom · Bengaluru',
    );
    await tester.drag(
      find.byKey(const Key('asset-form-scroll')),
      const Offset(0, -900),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('asset-form-submit')));
    await tester.pumpAndSettle();

    expect(backend.updatedItem?.name, 'Royal Emerald');
    expect(
      backend.updatedItem?.location,
      'MG Road Showroom · Bengaluru',
    );
    expect(find.text('MG Road Showroom · Bengaluru'), findsOneWidget);

    // Allow update SnackBar to clear and delete asset with confirmation dialog
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('asset-details-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('asset-details-delete')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('delete-asset-confirm-dialog')), findsOneWidget);

    await tester.tap(find.byKey(const Key('delete-asset-confirm')));
    await tester.pumpAndSettle();

    expect(backend.deletedIds, contains('asset-emerald'));
    expect(find.byKey(const Key('asset-listing-screen')), findsOneWidget);
    expect(find.text('1 asset'), findsOneWidget);
    expect(find.text('Morning Sage'), findsOneWidget);
  });

  testWidgets(
      'Add asset form validates, uploads images and saves new asset to Firebase',
      (tester) async {
    configurePhoneViewport(tester);
    final state = HomeState();
    await state.load();
    final backend = _FakeAssetBackend([]);
    final repo = AssetRepository(backend: backend);

    final png1x1 = Uint8List.fromList([
      0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
      0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
      0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
      0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
      0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
      0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
    ]);

    await tester.pumpWidget(
      MaterialApp(
        home: AssetFormScreen(
          state: state,
          repository: repo,
          imagePicker: () async => [
            XFile.fromData(
              png1x1,
              name: 'studio_wall.png',
              path: 'studio_wall.png',
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('asset-form-screen')), findsOneWidget);

    // Validation blocks incomplete form submission
    await tester.drag(
      find.byKey(const Key('asset-form-scroll')),
      const Offset(0, -900),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('asset-form-submit')));
    await tester.pumpAndSettle();

    await tester.drag(
      find.byKey(const Key('asset-form-scroll')),
      const Offset(0, 900),
    );
    await tester.pumpAndSettle();
    expect(find.text('Enter an asset name'), findsOneWidget);
    expect(
      find.text('Enter a description (at least 5 characters)'),
      findsOneWidget,
    );

    // Upload image via gallery callback
    await tester.tap(find.byKey(const Key('asset-form-pick-images')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('asset-form-file-thumb-0')), findsOneWidget);
    expect(find.text('1 selected'), findsOneWidget);

    // Fill name, category, description and location
    await tester.enterText(
      find.byKey(const Key('asset-form-name')),
      'Verdant Gold Wall',
    );
    await tester.tap(find.byKey(const Key('asset-form-category')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bold').last);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('asset-form-description')),
      'Deep botanical paint finish curated for modern living spaces.',
    );
    await tester.enterText(
      find.byKey(const Key('asset-form-location')),
      'Koramangala Studio · Bengaluru',
    );

    await tester.drag(
      find.byKey(const Key('asset-form-scroll')),
      const Offset(0, -900),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('asset-form-submit')));
    await tester.pumpAndSettle();

    expect(backend.uploadedImageCount, 1);
    expect(backend.createdItem?.name, 'Verdant Gold Wall');
    expect(backend.createdItem?.family, 'Bold');
    expect(backend.createdItem?.location, 'Koramangala Studio · Bengaluru');
    expect(
      backend.createdItem?.galleryImages.first,
      contains('studio_wall.png'),
    );
  });

  testWidgets(
      'Community map shows available assets with interactive markers and opens details',
      (tester) async {
    configurePhoneViewport(tester);
    final state = HomeState();
    await state.load();
    final backend = _FakeAssetBackend([
      const AssetItem(
        id: 'map-blore',
        name: 'Indiranagar Sage',
        family: 'Cool',
        hex: '#8FA693',
        finish: 'Matte',
        lrv: 54,
        price: 56,
        roomId: 'living',
        location: 'Indiranagar Studio · Bengaluru',
        availability: 'Available',
      ),
      const AssetItem(
        id: 'map-chennai',
        name: 'Coastal Ivory',
        family: 'Neutrals',
        hex: '#FAF6EE',
        finish: 'Eggshell',
        lrv: 90,
        price: 48,
        roomId: 'bedroom',
        location: 'Boat Club Gallery · Chennai',
        availability: 'Available',
      ),
      const AssetItem(
        id: 'map-reserved',
        name: 'Reserved Gold',
        family: 'Warm',
        hex: '#C69C43',
        finish: 'Satin',
        lrv: 48,
        price: 68,
        roomId: 'office',
        location: 'Koregaon Atelier · Pune',
        availability: 'Reserved',
      ),
    ]);
    final repo = AssetRepository(backend: backend);

    await tester.pumpWidget(
      PaintPickerApp(
        state: state,
        assetRepository: repo,
        skipIntro: true,
      ),
    );
    await tester.pumpAndSettle();

    // Go to Community tab and open Interactive Asset Map
    await tester.tap(find.byKey(const Key('nav-tab-community')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('community-open-map')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('community-map-screen')), findsOneWidget);
    expect(find.byKey(const Key('map-location-strip')), findsOneWidget);
    // Available filter shows only the 2 available assets by default
    expect(find.text('2 locations'), findsOneWidget);
    expect(find.byKey(const Key('map-marker-map-blore')), findsOneWidget);
    expect(find.byKey(const Key('map-marker-map-chennai')), findsOneWidget);
    expect(find.byKey(const Key('map-marker-map-reserved')), findsNothing);

    // Tapping Chennai marker updates selected callout card
    await tester.tap(find.byKey(const Key('map-marker-map-chennai')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('map-selected-card')),
        matching: find.text('Coastal Ivory'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('map-selected-card')),
        matching: find.text('Boat Club Gallery · Chennai'),
      ),
      findsOneWidget,
    );

    // Location strip chip selects Indiranagar Sage cleanly
    await tester.tap(find.byKey(const Key('map-chip-map-blore')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('map-selected-card')),
        matching: find.text('Indiranagar Sage'),
      ),
      findsOneWidget,
    );

    // Select Chennai again and open details
    await tester.tap(find.byKey(const Key('map-marker-map-chennai')));
    await tester.pumpAndSettle();

    // Tapping View Details opens AssetDetailsScreen
    await tester.tap(find.byKey(const Key('map-view-details')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('asset-details-screen')), findsOneWidget);
    expect(find.text('Coastal Ivory'), findsWidgets);
  });

  testWidgets('Community needs screen reports requests, filters, and updates status',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    configurePhoneViewport(tester);

    final authBackend = _FakeAuthBackend();
    final authService = AuthService(backend: authBackend);
    await authService.signInWithEmail(
      email: 'member@assetra.app',
      password: 'password123',
    );
    final assetRepo = AssetRepository(backend: _FakeAssetBackend(const []));
    final needsBackend = _FakeNeedsBackend([
      const CommunityNeed(
        id: 'need-1',
        title: 'Sage Paint Pots for Community Library',
        category: 'Wall Paint',
        description: 'Need 4L matte Sage Whisper for reading room.',
        location: 'Indiranagar · Bengaluru',
        urgency: NeedUrgency.high,
        status: NeedStatus.open,
        requesterName: 'Ananya Rao',
        requesterEmail: 'ananya@assetra.app',
        createdAtMs: 1700000000000,
      ),
      const CommunityNeed(
        id: 'need-2',
        title: 'Evening Lighting Shade Match',
        category: 'Colour Consult',
        description: 'Warm ivory swatches for warm lamps.',
        location: 'Koregaon Park · Pune',
        urgency: NeedUrgency.medium,
        status: NeedStatus.inReview,
        requesterName: 'Vikram Menon',
        requesterEmail: 'vikram@assetra.app',
        createdAtMs: 1699990000000,
      ),
    ]);
    final needsRepo = NeedsRepository(backend: needsBackend);

    await tester.pumpWidget(
      PaintPickerApp(
        state: HomeState(),
        authService: authService,
        assetRepository: assetRepo,
        needsRepository: needsRepo,
        skipIntro: true,
      ),
    );
    await tester.pumpAndSettle();

    // Navigate to Community tab and open Community Needs
    await tester.tap(find.text('Community'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('community-open-needs')));
    await tester.tap(find.byKey(const Key('community-open-needs')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('community-needs-screen')), findsOneWidget);
    expect(find.text('Sage Paint Pots for Community Library'), findsOneWidget);
    expect(find.text('Evening Lighting Shade Match'), findsOneWidget);

    // Report a new community need via bottom sheet
    await tester.tap(find.byKey(const Key('needs-report-fab')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('report-need-sheet')), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('need-title-input')),
      'Terracotta Exterior Primer',
    );
    await tester.enterText(
      find.byKey(const Key('need-location-input')),
      'Jayanagar · Bengaluru',
    );
    await tester.enterText(
      find.byKey(const Key('need-description-input')),
      'Need 2L breathable mineral primer for courtyard.',
    );
    await tester.ensureVisible(find.byKey(const Key('need-submit-button')));
    await tester.tap(find.byKey(const Key('need-submit-button')));
    await tester.pumpAndSettle();

    expect(needsBackend.lastSavedNeed?.title, 'Terracotta Exterior Primer');
    expect(needsBackend.lastSavedNeed?.status, NeedStatus.open);
    expect(find.text('Terracotta Exterior Primer'), findsOneWidget);

    // Filter by In Review status
    await tester.tap(find.byKey(const Key('needs-filter-in-review')));
    await tester.pumpAndSettle();
    expect(find.text('Evening Lighting Shade Match'), findsOneWidget);
    expect(find.text('Terracotta Exterior Primer'), findsNothing);

    // Reset filter and search by keyword
    await tester.tap(find.byKey(const Key('needs-filter-all')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('needs-search')), 'Sage');
    await tester.pumpAndSettle();
    expect(find.text('Sage Paint Pots for Community Library'), findsOneWidget);
    expect(find.text('Evening Lighting Shade Match'), findsNothing);

    await tester.enterText(find.byKey(const Key('needs-search')), '');
    await tester.pumpAndSettle();

    // Scroll card clearly into view and open timeline sheet for need-1
    await tester.drag(
      find.byKey(const Key('needs-scroll')),
      const Offset(0, -340),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('need-track-need-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('need-track-need-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('need-status-sheet')), findsOneWidget);

    await tester.tap(find.byKey(const Key('sheet-status-fulfilled')));
    await tester.pumpAndSettle();
    expect(needsBackend.lastUpdatedId, 'need-1');
    expect(needsBackend.lastUpdatedStatus, NeedStatus.fulfilled);

    // Scroll back up to reveal filter chips and verify tracked state
    await tester.scrollUntilVisible(
      find.byKey(const Key('needs-filter-fulfilled')),
      -200,
      scrollable: find.descendant(
        of: find.byKey(const Key('needs-scroll')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('needs-filter-fulfilled')));
    await tester.pumpAndSettle();
    expect(find.text('Sage Paint Pots for Community Library'), findsOneWidget);
    expect(find.text('Evening Lighting Shade Match'), findsNothing);
  });

  testWidgets(
      'Community members screen shows profiles, volunteer info, filters and contact options',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    configurePhoneViewport(tester);

    final authBackend = _FakeAuthBackend();
    final authService = AuthService(backend: authBackend);
    await authService.signInWithEmail(
      email: 'member@assetra.app',
      password: 'password123',
    );
    final assetRepo = AssetRepository(backend: _FakeAssetBackend(const []));
    final membersBackend = _FakeMembersBackend([
      const CommunityMember(
        id: 'member-1',
        name: 'Ananya Rao',
        role: 'Colour & Material Lead',
        location: 'Indiranagar · Bengaluru',
        bio: 'Leads neighbourhood library paint drives and mineral finish clinics.',
        volunteerHours: 84,
        projectsSupported: 14,
        availability: VolunteerAvailability.active,
        skills: ['Daylight Matching', 'Limewash Prep'],
        phone: '+91 98450 21490',
        email: 'ananya@assetra.app',
        preferredContact: 'Phone / WhatsApp',
        isVerifiedVolunteer: true,
        joinedYear: 2024,
      ),
      const CommunityMember(
        id: 'member-2',
        name: 'Vikram Menon',
        role: 'Lighting & Finish Advisor',
        location: 'Koregaon Park · Pune',
        bio: 'Pairs warm tungsten lighting with calming sage and ivory interiors.',
        volunteerHours: 56,
        projectsSupported: 9,
        availability: VolunteerAvailability.weekends,
        skills: ['Tungsten Pairing', 'Trim Finishes'],
        phone: '+91 98220 44180',
        email: 'vikram@assetra.app',
        preferredContact: 'Email',
        isVerifiedVolunteer: true,
        joinedYear: 2025,
      ),
    ]);
    final membersRepo = MembersRepository(backend: membersBackend);

    await tester.pumpWidget(
      PaintPickerApp(
        state: HomeState(),
        authService: authService,
        assetRepository: assetRepo,
        membersRepository: membersRepo,
        skipIntro: true,
      ),
    );
    await tester.pumpAndSettle();

    // Open Community tab and navigate to Community Members
    await tester.tap(find.text('Community'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('community-open-members')));
    await tester.tap(find.byKey(const Key('community-open-members')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('community-members-screen')), findsOneWidget);
    expect(find.text('Ananya Rao'), findsOneWidget);
    expect(find.text('84 hrs volunteered'), findsOneWidget);

    final membersScrollable = find
        .descendant(
          of: find.byKey(const Key('members-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;

    // Filter by Weekends Only availability to surface Vikram Menon
    await tester.tap(find.byKey(const Key('members-filter-weekends-only')));
    await tester.pumpAndSettle();
    expect(find.text('Vikram Menon'), findsOneWidget);
    expect(find.text('Ananya Rao'), findsNothing);

    // Reset filter and search by volunteer skill
    await tester.tap(find.byKey(const Key('members-filter-all')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('members-search')), 'Limewash');
    await tester.pumpAndSettle();
    expect(find.text('Ananya Rao'), findsOneWidget);
    expect(find.text('Vikram Menon'), findsNothing);

    await tester.enterText(find.byKey(const Key('members-search')), '');
    await tester.pumpAndSettle();

    // Join directory as a volunteer
    await tester.tap(find.byKey(const Key('members-join-fab')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('join-member-sheet')), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('member-name-input')),
      'Riya Deshmukh',
    );
    await tester.enterText(
      find.byKey(const Key('member-role-input')),
      'Eco Finish Advisor',
    );
    await tester.enterText(
      find.byKey(const Key('member-location-input')),
      'Jayanagar · Bengaluru',
    );
    await tester.enterText(
      find.byKey(const Key('member-phone-input')),
      '+91 98450 11223',
    );
    await tester.enterText(
      find.byKey(const Key('member-email-input')),
      'riya@assetra.app',
    );
    await tester.enterText(
      find.byKey(const Key('member-skills-input')),
      'Mural Grid, Wall Prep',
    );
    await tester.enterText(
      find.byKey(const Key('member-bio-input')),
      'Weekend volunteer supporting school classroom murals.',
    );

    await tester.scrollUntilVisible(
      find.byKey(const Key('member-submit-button')),
      180,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('join-member-sheet')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('member-submit-button')));
    await tester.pumpAndSettle();

    expect(membersBackend.lastSavedMember?.name, 'Riya Deshmukh');
    await tester.scrollUntilVisible(
      find.text('Riya Deshmukh'),
      180,
      scrollable: membersScrollable,
    );
    await tester.pumpAndSettle();
    expect(find.text('Riya Deshmukh'), findsOneWidget);

    // Scroll back up to Ananya Rao and open profile + contact options
    await tester.scrollUntilVisible(
      find.byKey(const Key('member-profile-btn-member-1')),
      -180,
      scrollable: membersScrollable,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('member-profile-btn-member-1')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('member-detail-sheet')), findsOneWidget);
    expect(find.text('84 volunteer hours'), findsOneWidget);
    expect(find.text('14 projects completed'), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const Key('detail-contact-btn-member-1')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('detail-contact-btn-member-1')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('member-contact-sheet')), findsOneWidget);
    expect(find.text('+91 98450 21490'), findsOneWidget);
    expect(find.text('ananya@assetra.app'), findsOneWidget);

    // Send a quick volunteer note
    await tester.enterText(
      find.byKey(const Key('contact-message-input')),
      'Can we coordinate Saturday brush lending?',
    );
    await tester.ensureVisible(find.byKey(const Key('contact-send-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('contact-send-button')));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Message sent to Ananya Rao: "Can we coordinate Saturday brush lending?"',
      ),
      findsOneWidget,
    );
  });

  testWidgets(
      'Learning center displays resources, tutorials, tracks progress and unlocks badges',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    configurePhoneViewport(tester);

    final authBackend = _FakeAuthBackend();
    final authService = AuthService(backend: authBackend);
    await authService.signInWithEmail(
      email: 'learner@assetra.app',
      password: 'password123',
    );
    final assetRepo = AssetRepository(backend: _FakeAssetBackend(const []));
    final learningBackend = _FakeLearningBackend();
    final learningRepo = LearningRepository(backend: learningBackend);

    await tester.pumpWidget(
      PaintPickerApp(
        state: HomeState(),
        authService: authService,
        assetRepository: assetRepo,
        learningRepository: learningRepo,
        skipIntro: true,
      ),
    );
    await tester.pumpAndSettle();

    // Open Learning Center from Community tab
    await tester.tap(find.text('Community'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('community-open-learning')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('community-open-learning')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('learning-center-screen')), findsOneWidget);
    expect(find.text('0% Complete'), findsOneWidget);
    expect(find.text('0/6'), findsOneWidget);
    expect(find.text('0/5'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('badge-status-badge-first-step')),
        matching: find.text('Locked'),
      ),
      findsOneWidget,
    );

    final learningScrollable = find
        .descendant(
          of: find.byKey(const Key('learning-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;

    // Scroll to Tutorial filter and filter lessons
    await tester.scrollUntilVisible(
      find.byKey(const Key('learning-filter-tutorial')),
      180,
      scrollable: learningScrollable,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('learning-filter-tutorial')));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('learning-open-lesson-prep-primer')),
      180,
      scrollable: learningScrollable,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('learning-open-lesson-prep-primer')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('lesson-detail-sheet')), findsOneWidget);
    expect(find.text('Key Takeaways'), findsOneWidget);
    expect(find.text('Tutorial Checklist'), findsOneWidget);

    final sheetScrollable = find
        .descendant(
          of: find.byKey(const Key('lesson-detail-sheet')),
          matching: find.byType(Scrollable),
        )
        .first;

    // Check Step 1 and mark tutorial complete
    await tester.scrollUntilVisible(
      find.byKey(const Key('lesson-step-lesson-prep-primer-0')),
      140,
      scrollable: sheetScrollable,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('lesson-step-lesson-prep-primer-0')));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('lesson-complete-button')),
      160,
      scrollable: sheetScrollable,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('lesson-complete-button')));
    await tester.pumpAndSettle();

    expect(learningBackend.savedIds.contains('lesson-prep-primer'), isTrue);

    // Verify Completed filter retains finished tutorial
    await tester.scrollUntilVisible(
      find.byKey(const Key('learning-filter-completed')),
      -180,
      scrollable: learningScrollable,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('learning-filter-completed')));
    await tester.pumpAndSettle();
    expect(find.text('Wall Prep & Primer Walkthrough'), findsOneWidget);

    // Scroll back up to verify progress ratio and badge unlock
    await tester.scrollUntilVisible(
      find.byKey(const Key('learning-progress-card')),
      -180,
      scrollable: learningScrollable,
    );
    await tester.pumpAndSettle();
    expect(find.text('17% Complete'), findsOneWidget);
    expect(find.text('1/6'), findsOneWidget);
    expect(find.text('1/5'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('badge-status-badge-first-step')),
        matching: find.text('Unlocked'),
      ),
      findsOneWidget,
    );

    // Navigate back and also verify entry from Profile tab
    await tester.tap(find.byKey(const Key('learning-back')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const Key('profile-learning-center')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-learning-center')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('learning-center-screen')), findsOneWidget);
    expect(find.text('17% Complete'), findsOneWidget);
  });

  testWidgets(
      'Activity tracker displays contributions, tasks, volunteer hours, and history',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    configurePhoneViewport(tester);

    final authBackend = _FakeAuthBackend();
    final authService = AuthService(backend: authBackend);
    await authService.signInWithEmail(
      email: 'tracker@assetra.app',
      password: 'password123',
    );
    final homeState = HomeState();
    homeState.signIn('tracker@assetra.app', name: 'Ananya Rao');
    homeState.addCustomColor(name: 'Forest Mint', hex: '#2E5E48');

    final assetRepo = AssetRepository(backend: _FakeAssetBackend(const []));
    final activityBackend = _FakeActivityBackend();
    final activityRepo = ActivityRepository(backend: activityBackend);

    await tester.pumpWidget(
      PaintPickerApp(
        state: homeState,
        authService: authService,
        assetRepository: assetRepo,
        activityRepository: activityRepo,
        skipIntro: true,
      ),
    );
    await tester.pumpAndSettle();

    // Open Activity Tracker from Home dashboard
    final homeScrollable = find
        .descendant(
          of: find.byKey(const Key('home-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.byKey(const Key('home-open-activity-tracker')),
      180,
      scrollable: homeScrollable,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home-open-activity-tracker')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('activity-tracker-screen')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('tracker-contributions-count'))).data,
      '2',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('tracker-tasks-count'))).data,
      '1',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('tracker-hours-count'))).data,
      '2.5h',
    );

    final trackerScrollable = find
        .descendant(
          of: find.byKey(const Key('tracker-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;

    // Complete a task and confirm task count + volunteer hours update
    await tester.scrollUntilVisible(
      find.byKey(const Key('tracker-task-task-low-voc-audit')),
      180,
      scrollable: trackerScrollable,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tracker-task-task-low-voc-audit')));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('tracker-summary-card')),
      -180,
      scrollable: trackerScrollable,
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const Key('tracker-tasks-count'))).data,
      '2',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('tracker-hours-count'))).data,
      '4h',
    );

    // Log new volunteer activity via FAB bottom sheet
    await tester.tap(find.byKey(const Key('tracker-log-fab')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('log-activity-sheet')), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('activity-title-input')),
      'Reading Room Coat Shift',
    );
    await tester.enterText(
      find.byKey(const Key('activity-hours-input')),
      '2.5',
    );
    await tester.enterText(
      find.byKey(const Key('activity-location-input')),
      'Indiranagar · Bengaluru',
    );
    await tester.enterText(
      find.byKey(const Key('activity-detail-input')),
      'Applied second matte limewash coat.',
    );

    await tester.scrollUntilVisible(
      find.byKey(const Key('activity-submit-button')),
      160,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('log-activity-sheet')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('activity-submit-button')));
    await tester.pumpAndSettle();

    expect(activityBackend.lastSavedEntry?.title, 'Reading Room Coat Shift');
    expect(
      tester.widget<Text>(find.byKey(const Key('tracker-hours-count'))).data,
      '6.5h',
    );

    // Filter activity history by Volunteer Hours
    await tester.scrollUntilVisible(
      find.byKey(const Key('tracker-filter-volunteer')),
      180,
      scrollable: trackerScrollable,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tracker-filter-volunteer')));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Reading Room Coat Shift'),
      180,
      scrollable: trackerScrollable,
    );
    await tester.pumpAndSettle();
    expect(find.text('Reading Room Coat Shift'), findsOneWidget);
    expect(find.text('Shared Sage Whisper Swatch Kit'), findsNothing);

    // Reset filter and search history for HomeState studio activity
    await tester.scrollUntilVisible(
      find.byKey(const Key('tracker-filter-all')),
      -180,
      scrollable: trackerScrollable,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tracker-filter-all')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('tracker-search')),
      'Forest Mint',
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Mixed custom shade Forest Mint'),
      180,
      scrollable: trackerScrollable,
    );
    await tester.pumpAndSettle();
    expect(find.text('Mixed custom shade Forest Mint'), findsOneWidget);

    // Back out and verify Profile tab also launches Activity Tracker
    await tester.tap(find.byKey(const Key('tracker-back')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const Key('profile-activity-tracker')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-activity-tracker')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('activity-tracker-screen')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('tracker-hours-count'))).data,
      '6.5h',
    );
  });

  testWidgets(
      'Notifications page shows asset updates, community requests, alerts and read/unread toggles',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    configurePhoneViewport(tester);

    final authBackend = _FakeAuthBackend();
    final authService = AuthService(backend: authBackend);
    await authService.signInWithEmail(
      email: 'inbox@assetra.app',
      password: 'password123',
    );
    final homeState = HomeState();
    homeState.signIn('inbox@assetra.app', name: 'Ananya Rao');

    final assetRepo = AssetRepository(backend: _FakeAssetBackend(const []));
    final notificationsBackend = _FakeNotificationsBackend();
    final notificationsRepo = NotificationsRepository(
      backend: notificationsBackend,
    );

    await tester.pumpWidget(
      PaintPickerApp(
        state: homeState,
        authService: authService,
        assetRepository: assetRepo,
        notificationsRepository: notificationsRepo,
        skipIntro: true,
      ),
    );
    await tester.pumpAndSettle();

    // Open Studio Notifications sheet from Home bell icon and navigate to full page
    await tester.tap(find.byKey(const Key('home-notifications')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const Key('sheet-open-notifications')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sheet-open-notifications')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('notifications-screen')), findsOneWidget);
    expect(find.text('4 unread'), findsOneWidget);
    expect(find.text('Botanical Forest Stock Refreshed'), findsOneWidget);

    final notifScrollable = find
        .descendant(
          of: find.byKey(const Key('notifications-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;

    // Filter by Important Alert
    await tester.scrollUntilVisible(
      find.byKey(const Key('notifications-filter-alerts')),
      140,
      scrollable: notifScrollable,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('notifications-filter-alerts')));
    await tester.pumpAndSettle();
    expect(find.text('Humidity Advisory for Exterior Coats'), findsOneWidget);
    expect(find.text('Botanical Forest Stock Refreshed'), findsNothing);

    // Filter by Community Request
    await tester.tap(find.byKey(const Key('notifications-filter-requests')));
    await tester.pumpAndSettle();
    expect(find.text('New Request: Sage Paint Pots'), findsOneWidget);

    // Reset filter and toggle single notification read -> unread -> read
    await tester.tap(find.byKey(const Key('notifications-filter-all')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('notification-toggle-read-notif-asset-1')),
      160,
      scrollable: notifScrollable,
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const Key('notification-toggle-read-notif-asset-1')),
    );
    await tester.pumpAndSettle();
    expect(notificationsBackend.savedReadStates['notif-asset-1'], isTrue);
    expect(
      find.descendant(
        of: find.byKey(const Key('notification-status-pill-notif-asset-1')),
        matching: find.text('Read'),
      ),
      findsOneWidget,
    );

    // Scroll back up to verify unread counter decreased to 3 unread
    await tester.scrollUntilVisible(
      find.byKey(const Key('notifications-unread-badge')),
      -160,
      scrollable: notifScrollable,
    );
    await tester.pumpAndSettle();
    expect(find.text('3 unread'), findsOneWidget);

    // Toggle back to unread
    await tester.scrollUntilVisible(
      find.byKey(const Key('notification-toggle-read-notif-asset-1')),
      160,
      scrollable: notifScrollable,
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const Key('notification-toggle-read-notif-asset-1')),
    );
    await tester.pumpAndSettle();
    expect(notificationsBackend.savedReadStates['notif-asset-1'], isFalse);
    expect(
      find.descendant(
        of: find.byKey(const Key('notification-status-pill-notif-asset-1')),
        matching: find.text('Unread'),
      ),
      findsOneWidget,
    );

    // Scroll up to summary card, verify 4 unread, and mark all read
    await tester.scrollUntilVisible(
      find.byKey(const Key('notifications-mark-all-read')),
      -160,
      scrollable: notifScrollable,
    );
    await tester.pumpAndSettle();
    expect(find.text('4 unread'), findsOneWidget);
    await tester.tap(find.byKey(const Key('notifications-mark-all-read')));
    await tester.pumpAndSettle();
    expect(notificationsBackend.lastMarkAllIds.length, 4);
    expect(find.text('0 unread'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const Key('notifications-filter-unread')),
      140,
      scrollable: notifScrollable,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('notifications-filter-unread')));
    await tester.pumpAndSettle();
    expect(find.text('No matching notifications'), findsOneWidget);

    // Navigate back and verify entry from Profile tab
    await tester.tap(find.byKey(const Key('notifications-back')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const Key('profile-notifications')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-notifications')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('notifications-screen')), findsOneWidget);
    expect(find.text('0 unread'), findsOneWidget);
  });
}
