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
import '../../../core/widgets/yatrio_app_bar.dart';
import '../../../core/widgets/yatrio_card.dart';
import '../../../data/models/city.dart';
import '../../../state/app_state.dart';
import '../../offline_transit/providers/transit_provider.dart';

/// City Selection screen with Delhi set as the active GTFS city.
class CitySelectionScreen extends StatefulWidget {
  const CitySelectionScreen({super.key});

  @override
  State<CitySelectionScreen> createState() => _CitySelectionScreenState();
}

class _CitySelectionScreenState extends State<CitySelectionScreen> {
  String _selectedCityId = 'delhi';

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final transitProvider = context.watch<TransitProvider>();
    final lang = appState.languageCode;
    final gtfsMeta = transitProvider.metadata;
    final cities = [
      City(
        id: 'delhi',
        name: 'Delhi',
        state: gtfsMeta != null
            ? 'Delhi NCR • Offline GTFS (${gtfsMeta.feedVersion})'
            : 'Delhi NCR (GTFS)',
        isAvailable: true,
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.mistSurface,
      appBar: YatrioAppBar(
        title: AppStrings.tr('selectCity', lang),
        showBackButton: true,
        onBackPressed: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(RoutePaths.onboarding);
          }
        },
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  SizedBox(
                    height: 176,
                    width: double.infinity,
                    child: Image.asset(
                      AppAssets.onboardingHero,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const _CityBannerFallback(),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(AppDimensions.gutterLg),
                    child: Column(
                      children: cities.map((city) {
                        final isSelected =
                            city.isAvailable && _selectedCityId == city.id;
                        return Padding(
                          padding: const EdgeInsets.only(
                            bottom: AppDimensions.gutterMd,
                          ),
                          child: Opacity(
                            opacity: city.isAvailable ? 1.0 : 0.72,
                            child: YatrioCard(
                              padding: EdgeInsets.all(
                                city.isAvailable
                                    ? AppDimensions.gutterMd
                                    : AppDimensions.gutterLg,
                              ),
                              borderColor: isSelected
                                  ? AppColors.royalCobalt
                                  : AppColors.outlineVariant,
                              borderWidth: isSelected ? 2 : 1,
                              showShadow: isSelected,
                              onTap: () {
                                if (city.isAvailable) {
                                  setState(() => _selectedCityId = city.id);
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Other cities are coming soon. Delhi is active with offline GTFS transit.',
                                      ),
                                    ),
                                  );
                                }
                              },
                              child: Row(
                                children: [
                                  if (city.isAvailable) ...[
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(
                                        AppDimensions.radiusMd,
                                      ),
                                      child: SizedBox(
                                        width: 56,
                                        height: 48,
                                        child: Image.asset(
                                          AppAssets.onboardingHero,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) => Container(
                                            color: AppColors.iceBlue,
                                            child: const Icon(
                                              Icons.location_city,
                                              color: AppColors.royalCobalt,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(
                                      width: AppDimensions.gutterMd,
                                    ),
                                  ],
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          city.name,
                                          style: city.isAvailable
                                              ? AppTextStyles.titleMd
                                              : AppTextStyles.titleSm,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          city.state,
                                          style: AppTextStyles.bodySm,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    isSelected
                                        ? Icons.radio_button_checked
                                        : Icons.radio_button_unchecked,
                                    color: isSelected
                                        ? AppColors.royalCobalt
                                        : AppColors.outline,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.gutterLg,
                AppDimensions.gutterMd,
                AppDimensions.gutterLg,
                AppDimensions.gutterXl,
              ),
              child: PrimaryButton(
                label: AppStrings.tr('continueLabel', lang),
                trailingIcon: Icons.arrow_forward,
                onPressed: () async {
                  await appState.completeOnboarding(cityId: _selectedCityId);
                  if (context.mounted) {
                    context.go(RoutePaths.home);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CityBannerFallback extends StatelessWidget {
  const _CityBannerFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.royalCobalt, AppColors.brandAzure],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      alignment: Alignment.center,
      child: const Icon(
        Icons.account_balance,
        size: 56,
        color: AppColors.white,
      ),
    );
  }
}
