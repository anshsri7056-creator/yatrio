import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/routing/route_names.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/yatrio_logo.dart';
import '../../../features/offline_transit/providers/transit_provider.dart';
import '../../../state/app_state.dart';

/// Deep-navy branded splash screen with auto-routing.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    this.autoNavigateDelay = const Duration(milliseconds: 1400),
  });

  final Duration autoNavigateDelay;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _navigationTimer;

  @override
  void initState() {
    super.initState();
    _scheduleBootstrap();
  }

  void _scheduleBootstrap() {
    Future<void>.microtask(() async {
      if (!mounted) return;
      final appState = context.read<AppState>();
      final transit = context.read<TransitProvider>();
      final router = GoRouter.of(context);

      // Run initialization in parallel with the splash display delay.
      await Future.wait([
        Future<void>.delayed(widget.autoNavigateDelay),
        appState.initialize(),
        transit.initialize(),
      ]);
      if (!mounted) return;

      if (transit.databaseError != null && !transit.isDatasetReady) {
        final dbHelper = DatabaseHelper();
        final db = await dbHelper.database;
        if (db != null) {
          final imported = await dbHelper.isFullDatasetImported();
          if (!mounted) return;
          if (!imported) {
            router.go(RoutePaths.gtfsImport);
            return;
          }
        }
      }

      if (appState.onboardingCompleted) {
        router.go(RoutePaths.home);
      } else {
        router.go(RoutePaths.onboarding);
      }
    });
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.select<AppState, String>((s) => s.languageCode);

    return Scaffold(
      backgroundColor: AppColors.deepNavy,
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(
                  left: AppDimensions.gutterSm,
                  top: AppDimensions.gutterSm,
                ),
                child: IconButton(
                  tooltip: 'Continue',
                  onPressed: () {
                    final done = context.read<AppState>().onboardingCompleted;
                    context.go(done ? RoutePaths.home : RoutePaths.onboarding);
                  },
                  icon: const Icon(
                    Icons.chevron_left,
                    color: AppColors.onPrimaryContainer,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.gutterXl,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const YatrioLogo(
                    key: Key('splash_yatrio_logo'),
                    size: 108,
                    withCircleBackdrop: true,
                  ),
                  const SizedBox(height: AppDimensions.gutterMd),
                  Text(
                    AppStrings.tr('appName', lang),
                    style: AppTextStyles.displayLgMobile.copyWith(
                      color: AppColors.white,
                      fontSize: 38,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.gutterSm),
                  Text(
                    AppStrings.tr('tagline', lang),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodyMd.copyWith(
                      color: AppColors.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: AppDimensions.gutterXl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.gutterLg,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusLg,
                      ),
                      child: SizedBox(
                        height: 140,
                        width: double.infinity,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              AppAssets.splashBg,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                color: AppColors.brandNavy,
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.location_city,
                                  size: 48,
                                  color: AppColors.onPrimaryContainer,
                                ),
                              ),
                            ),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: [
                                    AppColors.deepNavy,
                                    Colors.transparent,
                                    AppColors.deepNavy.withValues(alpha: 0.55),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDimensions.gutterMd),
                  Text(
                    AppStrings.tr('poweredByBhopal', lang),
                    style: AppTextStyles.labelMd.copyWith(
                      color: AppColors.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.gutterMd),
                  const SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: AppColors.white,
                      backgroundColor: AppColors.brandNavy,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
