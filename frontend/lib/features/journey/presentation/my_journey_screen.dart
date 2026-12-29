import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/routing/route_names.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../core/widgets/yatrio_app_bar.dart';
import '../../../core/widgets/yatrio_card.dart';
import '../../../state/app_state.dart';
import '../../../state/journey_state.dart';

/// Bottom-navigation My Journey screen showing active and completed demo trips.
class MyJourneyScreen extends StatelessWidget {
  const MyJourneyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final lang = context.select<AppState, String>((s) => s.languageCode);
    final journeyState = context.watch<JourneyState>();
    final active = journeyState.activeJourney;
    final completed = journeyState.completedJourneys;

    return Scaffold(
      backgroundColor: AppColors.mistSurface,
      appBar: YatrioAppBar(title: AppStrings.tr('navMyJourney', lang)),
      body: (active == null && completed.isEmpty)
          ? EmptyState(
              icon: Icons.confirmation_number_outlined,
              title: 'No bus journeys yet',
              subtitle: 'Search for a Delhi bus stop like Kashmere Gate and start navigation to track your ride here.',
              actionLabel: 'Plan a Journey',
              onAction: () => context.go(RoutePaths.home),
            )
          : ListView(
              padding: const EdgeInsets.all(AppDimensions.gutterLg),
              children: [
                if (active != null) ...[
                  Text('Active Journey', style: AppTextStyles.titleMd),
                  const SizedBox(height: AppDimensions.gutterSm),
                  YatrioCard(
                    key: const Key('active_journey_card'),
                    borderColor: AppColors.royalCobalt,
                    borderWidth: 1.5,
                    showShadow: true,
                    onTap: () => context.push(RoutePaths.navigation),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.directions_bus,
                                  color: AppColors.royalCobalt,
                                ),
                                const SizedBox(width: AppDimensions.gutterSm),
                                Text(
                                  'Bus ${active.route.busNumber}',
                                  style: AppTextStyles.monoRouteCode,
                                ),
                              ],
                            ),
                            StatusChip(
                              label: journeyState.isPaused
                                  ? 'Paused (Demo)'
                                  : 'In Progress (Demo)',
                              backgroundColor: AppColors.greenContainer,
                              textColor: AppColors.green,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppDimensions.gutterSm),
                        Text(
                          '${active.route.boardingStopName} → ${active.route.destinationStopName}',
                          style: AppTextStyles.titleSm,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Next Stop: ${journeyState.nextStopName} • ~${journeyState.etaMinutes} min left',
                          style: AppTextStyles.bodySm,
                        ),
                        const SizedBox(height: AppDimensions.gutterMd),
                        PrimaryButton(
                          label: 'Resume Navigation',
                          trailingIcon: Icons.navigation_outlined,
                          onPressed: () => context.push(RoutePaths.navigation),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppDimensions.gutterXl),
                ],
                if (completed.isNotEmpty) ...[
                  Text('Recent Completed Trips', style: AppTextStyles.titleMd),
                  const SizedBox(height: AppDimensions.gutterSm),
                  ...completed.map((trip) {
                    return Padding(
                      padding: const EdgeInsets.only(
                        bottom: AppDimensions.gutterMd,
                      ),
                      child: YatrioCard(
                        key: Key('completed_journey_${trip.id}'),
                        onTap: () => context.push(
                          RoutePaths.busDetails,
                          extra: trip.route,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.directions_bus,
                                      color: AppColors.royalCobalt,
                                      size: 20,
                                    ),
                                    const SizedBox(
                                      width: AppDimensions.gutterSm,
                                    ),
                                    Text(
                                      'Bus ${trip.route.busNumber}',
                                      style: AppTextStyles.monoMd.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                const StatusChip(
                                  label: 'Completed (Demo)',
                                  backgroundColor: AppColors.iceBlue,
                                  textColor: AppColors.royalCobalt,
                                ),
                              ],
                            ),
                            const SizedBox(height: AppDimensions.gutterSm),
                            Text(
                              '${trip.route.boardingStopName} → ${trip.route.destinationStopName}',
                              style: AppTextStyles.titleSm,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              Formatters.journeyTimestamp(
                                trip.completedAt ?? trip.startedAt,
                              ),
                              style: AppTextStyles.bodySm,
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ],
            ),
    );
  }
}
