import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/routing/route_names.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../state/app_state.dart';

/// Welcome onboarding screen matching the Stitch hero illustration and CTA layout.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _activeDot = 0;

  static const _dotSubtitles = [
    'Navigate Delhi with ease – even offline!',
    'Compare bus routes, stops, and walking distances.',
    'Follow turn-by-turn bus stops with Sathi voice alerts.',
  ];

  @override
  Widget build(BuildContext context) {
    final lang = context.select<AppState, String>((s) => s.languageCode);
    final subtitle = _activeDot == 0
        ? AppStrings.tr('welcomeSubtitle', lang)
        : _dotSubtitles[_activeDot];

    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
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
                            tooltip: 'Back to splash',
                            onPressed: () => context.go(RoutePaths.splash),
                            icon: const Icon(
                              Icons.chevron_left,
                              color: AppColors.secondaryText,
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
                            ClipRRect(
                              borderRadius: BorderRadius.circular(
                                AppDimensions.radiusXl,
                              ),
                              child: Container(
                                height: 248,
                                width: double.infinity,
                                color: AppColors.iceBlue,
                                child: Image.asset(
                                  AppAssets.onboardingHero,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const Center(
                                    child: Icon(
                                      Icons.directions_bus_filled,
                                      size: 72,
                                      color: AppColors.royalCobalt,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppDimensions.gutterXl),
                            Text(
                              AppStrings.tr('welcomeTitle', lang),
                              textAlign: TextAlign.center,
                              style: AppTextStyles.headlineLgMobile,
                            ),
                            const SizedBox(height: AppDimensions.gutterSm),
                            AnimatedSwitcher(
                              duration: AppDimensions.stateChangeDuration,
                              child: Text(
                                subtitle,
                                key: ValueKey(subtitle),
                                textAlign: TextAlign.center,
                                style: AppTextStyles.bodyMd.copyWith(
                                  color: AppColors.secondaryText,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppDimensions.gutterXl),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(3, (index) {
                                final selected = index == _activeDot;
                                return Semantics(
                                  button: true,
                                  label: 'Onboarding highlight ${index + 1}',
                                  child: GestureDetector(
                                    onTap: () =>
                                        setState(() => _activeDot = index),
                                    child: AnimatedContainer(
                                      duration:
                                          AppDimensions.stateChangeDuration,
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                      ),
                                      width: selected ? 10 : 8,
                                      height: selected ? 10 : 8,
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? AppColors.royalCobalt
                                            : AppColors.outlineVariant,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppDimensions.gutterXl,
                          AppDimensions.gutterLg,
                          AppDimensions.gutterXl,
                          AppDimensions.gutterXl,
                        ),
                        child: PrimaryButton(
                          label: AppStrings.tr('getStarted', lang),
                          trailingIcon: Icons.arrow_forward,
                          onPressed: () => context.go(RoutePaths.citySelection),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
