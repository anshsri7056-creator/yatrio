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
import '../../../core/widgets/status_chip.dart';
import '../../../core/widgets/yatrio_app_bar.dart';
import '../../../core/widgets/yatrio_card.dart';
import '../../../data/models/bus_route.dart';
import '../../../state/app_state.dart';
import '../../../state/favourites_state.dart';
import '../../../state/journey_state.dart';
import 'widgets/stop_timeline.dart';

/// Detailed view of a bus route with working Route, Stops, and Schedule tabs.
class BusDetailsScreen extends StatefulWidget {
  const BusDetailsScreen({super.key, required this.route});

  final BusRoute route;

  @override
  State<BusDetailsScreen> createState() => _BusDetailsScreenState();
}

class _BusDetailsScreenState extends State<BusDetailsScreen> {
  int _selectedTabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final lang = context.select<AppState, String>((s) => s.languageCode);
    final favourites = context.watch<FavouritesState>();
    final isSaved = favourites.isRouteSaved(widget.route.id);

    final tabs = [
      AppStrings.tr('routeTab', lang),
      AppStrings.tr('stopsTab', lang),
      AppStrings.tr('scheduleTab', lang),
    ];

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: YatrioAppBar(
        title: 'Bus ${widget.route.busNumber}',
        showBackButton: true,
        actions: [
          IconButton(
            key: const Key('bus_details_save_button'),
            tooltip: isSaved
                ? AppStrings.tr('savedRoute', lang)
                : AppStrings.tr('saveRoute', lang),
            icon: Icon(isSaved ? Icons.favorite : Icons.favorite_border),
            onPressed: () {
              final added = favourites.toggleRoute(widget.route.id);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    added
                        ? 'Bus ${widget.route.busNumber} saved to My Favourites.'
                        : 'Removed Bus ${widget.route.busNumber} from My Favourites.',
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            SizedBox(
              height: 172,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    AppAssets.bus12aHero,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: AppColors.iceBlue,
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.directions_bus,
                        size: 64,
                        color: AppColors.royalCobalt,
                      ),
                    ),
                  ),
                  Positioned(
                    right: AppDimensions.gutterMd,
                    bottom: AppDimensions.gutterSm,
                    child: const StatusChip(
                      label: 'Illustrative Route',
                      backgroundColor: AppColors.iceBlue,
                      textColor: AppColors.royalCobalt,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              decoration: const BoxDecoration(
                color: AppColors.white,
                border: Border(
                  bottom: BorderSide(color: AppColors.outlineVariant),
                ),
              ),
              child: Row(
                children: List.generate(tabs.length, (index) {
                  final selected = _selectedTabIndex == index;
                  return Expanded(
                    child: InkWell(
                      key: Key('bus_details_tab_$index'),
                      onTap: () => setState(() => _selectedTabIndex = index),
                      child: AnimatedContainer(
                        duration: AppDimensions.stateChangeDuration,
                        padding: const EdgeInsets.symmetric(
                          vertical: AppDimensions.gutterMd,
                        ),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: selected
                                  ? AppColors.royalCobalt
                                  : Colors.transparent,
                              width: 2.5,
                            ),
                          ),
                        ),
                        child: Text(
                          tabs[index],
                          textAlign: TextAlign.center,
                          style: AppTextStyles.labelLg.copyWith(
                            color: selected
                                ? AppColors.royalCobalt
                                : AppColors.secondaryText,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: AppDimensions.stateChangeDuration,
                child: _buildTabBody(),
              ),
            ),
            Container(
              color: AppColors.white,
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.gutterLg,
                AppDimensions.gutterMd,
                AppDimensions.gutterLg,
                AppDimensions.gutterLg,
              ),
              child: PrimaryButton(
                key: const Key('start_navigation_button'),
                label: AppStrings.tr('startNavigation', lang),
                onPressed: () {
                  context.read<JourneyState>().startNavigation(widget.route);
                  context.push(RoutePaths.navigation);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabBody() {
    switch (_selectedTabIndex) {
      case 0:
        return SingleChildScrollView(
          key: const ValueKey('route_tab'),
          padding: const EdgeInsets.all(AppDimensions.gutterXl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StopTimeline(stopNames: widget.route.keyStopNames),
              const SizedBox(height: AppDimensions.gutterLg),
              Text(
                'Key stops shown above. Open the Stops tab for all ${widget.route.stopCount} illustrative stops.',
                style: AppTextStyles.bodySm,
              ),
            ],
          ),
        );
      case 1:
        return ListView.separated(
          key: const ValueKey('stops_tab'),
          padding: const EdgeInsets.all(AppDimensions.gutterLg),
          itemCount: widget.route.allStopNames.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final stopName = widget.route.allStopNames[index];
            final isFirst = index == 0;
            final isLast = index == widget.route.allStopNames.length - 1;
            return ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                radius: 14,
                backgroundColor: (isFirst || isLast)
                    ? AppColors.royalCobalt
                    : AppColors.iceBlue,
                child: Text(
                  '${index + 1}',
                  style: AppTextStyles.labelSm.copyWith(
                    color: (isFirst || isLast)
                        ? AppColors.white
                        : AppColors.royalCobalt,
                  ),
                ),
              ),
              title: Text(stopName, style: AppTextStyles.titleSm),
              trailing: isFirst
                  ? const StatusChip(
                      label: 'Board',
                      backgroundColor: AppColors.iceBlue,
                      textColor: AppColors.royalCobalt,
                    )
                  : isLast
                  ? const StatusChip(
                      label: 'Destination',
                      backgroundColor: AppColors.greenContainer,
                      textColor: AppColors.green,
                    )
                  : null,
            );
          },
        );
      default:
        return SingleChildScrollView(
          key: const ValueKey('schedule_tab'),
          padding: const EdgeInsets.all(AppDimensions.gutterLg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              YatrioCard(
                backgroundColor: AppColors.iceBlue,
                borderColor: AppColors.secondaryContainer,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Sample Frequency',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.titleSm,
                          ),
                        ),
                        const SizedBox(width: AppDimensions.gutterSm),
                        const StatusChip(
                          label: 'Illustrative Only',
                          backgroundColor: AppColors.white,
                          textColor: AppColors.royalCobalt,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.gutterSm),
                    Text(
                      widget.route.frequencyText,
                      style: AppTextStyles.titleMd.copyWith(
                        color: AppColors.royalCobalt,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Operating window: ${widget.route.operatingHours}',
                      style: AppTextStyles.bodySm,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.gutterLg),
              Text('Upcoming Sample Departures', style: AppTextStyles.titleSm),
              const SizedBox(height: AppDimensions.gutterSm),
              Wrap(
                spacing: AppDimensions.gutterSm,
                runSpacing: AppDimensions.gutterSm,
                children: widget.route.sampleDepartures
                    .map(
                      (time) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppDimensions.gutterMd,
                          vertical: AppDimensions.gutterSm,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.mistSurface,
                          borderRadius: BorderRadius.circular(
                            AppDimensions.radiusMd,
                          ),
                          border: Border.all(color: AppColors.outlineVariant),
                        ),
                        child: Text(time, style: AppTextStyles.monoMd),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: AppDimensions.gutterLg),
              Text(
                'Times shown are from the offline GTFS/demo schedule, not live bus arrivals.',
                style: AppTextStyles.bodySm,
              ),
            ],
          ),
        );
    }
  }
}
