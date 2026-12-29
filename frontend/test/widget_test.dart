import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yatrio/app.dart';
import 'package:yatrio/core/routing/route_names.dart';
import 'package:yatrio/core/theme/app_text_styles.dart';
import 'package:yatrio/state/app_state.dart';
import 'package:yatrio/state/journey_state.dart';

void main() {
  setUpAll(() {
    AppTextStyles.useGoogleFonts = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'First-launch flow: Splash -> Onboarding -> City Selection -> Home',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final appState = AppState();
      final journeyState = JourneyState(autoStartTicker: false);
      addTearDown(() {
        appState.dispose();
        journeyState.dispose();
      });

      await tester.pumpWidget(
        YatrioApp(
          appState: appState,
          journeyState: journeyState,
          initialLocation: RoutePaths.splash,
          splashDelay: const Duration(milliseconds: 50),
        ),
      );

      expect(find.text('Yatrio'), findsOneWidget);
      expect(find.text('Powered by Delhi'), findsOneWidget);

      // Wait for splash auto-navigation to Onboarding
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();

      expect(find.text('Welcome to Yatrio'), findsOneWidget);
      expect(find.text('Get Started'), findsOneWidget);

      await tester.tap(find.text('Get Started'));
      await tester.pumpAndSettle();

      expect(find.text('Select City'), findsOneWidget);
      expect(find.text('Delhi'), findsOneWidget);
      expect(find.text('Bhopal'), findsNothing);

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.text('Hello Traveller!'), findsOneWidget);
      expect(find.text('Where do you want to go?'), findsOneWidget);
      expect(find.text('My Favourites'), findsOneWidget);
      expect(find.text('Live Buses'), findsOneWidget);
    },
  );
}
