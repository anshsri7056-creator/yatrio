import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yatrio/core/routing/route_names.dart';
import 'package:yatrio/data/models/app_user.dart';
import 'package:yatrio/features/auth/presentation/sign_in_screen.dart';
import 'package:yatrio/providers/navigation_provider.dart';
import 'package:yatrio/state/app_state.dart';

Widget _buildSignInHarness(AppState appState, NavigationProvider navProvider) {
  final router = GoRouter(
    initialLocation: RoutePaths.signIn,
    routes: [
      GoRoute(
        path: RoutePaths.signIn,
        builder: (_, _) => const SignInScreen(),
      ),
      GoRoute(
        path: RoutePaths.home,
        builder: (_, _) => const Scaffold(body: Center(child: Text('Home Screen'))),
      ),
    ],
  );

  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AppState>.value(value: appState),
      ChangeNotifierProvider<NavigationProvider>.value(value: navProvider),
    ],
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  group('Login Flow Tests (Email/Password & Google OAuth)', () {
    testWidgets('Email and password login flow with bipulkr2175@gmail.com', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final appState = AppState();
      await appState.initialize();
      final navProvider = NavigationProvider();

      await tester.pumpWidget(_buildSignInHarness(appState, navProvider));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('signin_email_field')),
        'bipulkr2175@gmail.com',
      );
      await tester.enterText(
        find.byKey(const Key('signin_password_field')),
        'bipul123',
      );
      await tester.pump();

      final signInBtn = find.byKey(const Key('signin_submit_button'));
      await tester.ensureVisible(signInBtn);
      await tester.tap(signInBtn);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      expect(appState.currentUser.isGuest, isFalse);
      expect(appState.currentUser.email, 'bipulkr2175@gmail.com');
      expect(find.text('Home Screen'), findsOneWidget);
    });

    testWidgets('Google OAuth login button signs in and navigates to Home', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final appState = AppState();
      await appState.initialize();
      final navProvider = NavigationProvider();

      await tester.pumpWidget(_buildSignInHarness(appState, navProvider));
      await tester.pumpAndSettle();

      final googleBtn = find.textContaining('Google');
      expect(googleBtn, findsOneWidget);
      await tester.ensureVisible(googleBtn);
      await tester.tap(googleBtn);
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      expect(appState.currentUser.isGuest, isFalse);
      expect(find.text('Home Screen'), findsOneWidget);
    });

    test('AppState & NavigationProvider store JWT after Firebase OAuth exchange', () async {
      SharedPreferences.setMockInitialValues({});
      final appState = AppState();
      await appState.initialize();
      final navProvider = NavigationProvider();

      const oauthUser = AppUser(
        id: 'uid_google_bipul',
        name: 'Bipul Kumar',
        email: 'bipulkr2175@gmail.com',
        isGuest: false,
        authProvider: 'google.com',
      );
      await appState.setAuthenticatedUser(
        oauthUser,
        accessToken: 'backend_jwt_access',
        refreshToken: 'backend_jwt_refresh',
      );
      navProvider.setAuthToken(appState.backendAccessToken);

      expect(appState.currentUser.email, 'bipulkr2175@gmail.com');
      expect(appState.currentUser.authProvider, 'google.com');
      expect(appState.backendAccessToken, 'backend_jwt_access');
    });
  });
}
