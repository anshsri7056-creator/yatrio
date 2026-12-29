import 'package:material_ui/material_ui.dart' hide NavigationMode;
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/routing/route_names.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/secondary_button.dart';
import '../../../core/widgets/yatrio_app_bar.dart';
import '../../../data/repositories/transit_repository.dart';
import '../../../models/navigation_model.dart' show NavigationMode;
import '../../../providers/navigation_provider.dart';
import '../../../state/app_state.dart';
import '../../../state/favourites_state.dart';
import '../../../state/location_provider.dart';
import '../../offline_transit/models/offline_journey_option.dart';
import '../../offline_transit/providers/transit_provider.dart';
import '../../offline_transit/widgets/bus_route_card.dart';
import '../../offline_transit/widgets/offline_status_indicator.dart';
import '../../search/providers/search_provider.dart';
import 'widgets/route_card.dart';

/// Displays bus routes for a selected destination (offline GTFS when active, or local demo).
class RouteResultsScreen extends StatefulWidget {
  const RouteResultsScreen({super.key, required this.destination});

  final String destination;

  @override
  State<RouteResultsScreen> createState() => _RouteResultsScreenState();
}

class _RouteResultsScreenState extends State<RouteResultsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadGtfsIfSupported());
  }

  Future<void> _loadGtfsIfSupported() async {
    if (!mounted) return;
    final appState = context.read<AppState>();
    final transit = context.read<TransitProvider>();
    if (!transit.isCitySupportedByGtfs(appState.selectedCityId)) return;

    final searchProvider = context.read<SearchProvider?>();
    if (searchProvider != null && searchProvider.toStop != null) {
      if (searchProvider.journeyResults.isEmpty) {
        await searchProvider.findJourneys();
      }
      return;
    }

    final stops = await transit.searchStops(widget.destination);
    if (!mounted || stops.isEmpty) return;
    final userCoords = context.read<LocationProvider>().currentCoordinates;
    await transit.searchConnections(
      originCoords: userCoords,
      originStop: userCoords == null ? stops.first : null,
      destinationStop: stops.first,
    );
  }

  void _showStopsSheet(BuildContext context, OfflineJourneyOption option) {
    final allStops = option.legs.expand((l) => l.intermediateStops).toList();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.85,
          builder: (_, controller) => Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppDimensions.gutterLg),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Bus ${option.summaryBusNumbers} • ${allStops.length} Stops',
                        style: AppTextStyles.titleMd,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView.separated(
                  controller: controller,
                  itemCount: allStops.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, idx) {
                    final st = allStops[idx];
                    return ListTile(
                      dense: true,
                      leading: CircleAvatar(
                        radius: 13,
                        backgroundColor: AppColors.iceBlue,
                        child: Text(
                          '${idx + 1}',
                          style: AppTextStyles.labelSm.copyWith(
                            color: AppColors.royalCobalt,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      title: Text(
                        st.stopName.isNotEmpty ? st.stopName : st.stopId,
                        style: AppTextStyles.titleSm,
                      ),
                      trailing: Text(
                        st.departureTime.isNotEmpty ? st.departureTime : st.arrivalTime,
                        style: AppTextStyles.labelSm.copyWith(
                          color: AppColors.secondaryText,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _startGtfsNavigation(OfflineJourneyOption option) async {
    final firstLeg = option.legs.first;
    final lastLeg = option.legs.last;
    final transit = context.read<TransitProvider>();
    final nav = context.read<NavigationProvider>();
    final lang = context.read<AppState>().languageCode;

    final shapePoints = await transit.loadShapeForTrip(firstLeg.shapeId);
    final navStops = transit.buildNavigationStopsForLeg(firstLeg);
    await nav.startNavigation(
      originName: firstLeg.boardingStop.stopName,
      origin: firstLeg.boardingStop.latLng,
      destinationName: lastLeg.alightingStop.stopName,
      destination: lastLeg.alightingStop.latLng,
      stops: navStops,
      routePolyline: shapePoints,
      initialDurationSeconds: option.totalDurationMinutes * 60.0,
      languageCode: lang,
      initialMode: NavigationMode.demo,
      autoStartGpsStream: false,
    );
    if (mounted) {
      context.push(RoutePaths.navigation);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final lang = appState.languageCode;
    final favourites = context.watch<FavouritesState>();
    final transit = context.watch<TransitProvider>();
    final searchProvider = context.watch<SearchProvider?>();
    final gtfsActive = transit.isCitySupportedByGtfs(appState.selectedCityId);
    final gtfsOptions = (searchProvider != null && searchProvider.toStop != null)
        ? searchProvider.journeyResults
        : transit.journeyOptions;
    final isGtfsLoading = transit.isSearching || (searchProvider?.isPlanningJourneys ?? false);
    final routes = context.read<TransitRepository>().getRoutesForDestination(
      widget.destination,
    );

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: YatrioAppBar(
        title: '${AppStrings.tr('routesToPrefix', lang)} ${widget.destination}',
        showBackButton: true,
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            if (gtfsActive)
              Padding(
                padding: const EdgeInsets.all(AppDimensions.gutterMd),
                child: OfflineStatusIndicator(
                  metadata: transit.metadata,
                  errorMessage: transit.databaseError,
                ),
              )
            else
              Container(
                width: double.infinity,
                color: AppColors.iceBlue,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.gutterLg,
                  vertical: AppDimensions.gutterSm,
                ),
                child: Text(
                  'Offline Delhi transit routes & schedules (GTFS).',
                  style: AppTextStyles.bodySm.copyWith(
                    color: AppColors.royalCobalt,
                  ),
                ),
              ),
            Expanded(
              child: gtfsActive
                  ? (isGtfsLoading
                      ? const Center(child: CircularProgressIndicator())
                      : gtfsOptions.isEmpty
                          ? EmptyState(
                              icon: Icons.directions_bus_outlined,
                              title: 'No GTFS routes to ${widget.destination}',
                              subtitle:
                                  'No direct or 1-transfer buses found in the offline ${transit.metadata?.cityName ?? ''} GTFS schedule.',
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.all(AppDimensions.gutterLg),
                              itemCount: gtfsOptions.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: AppDimensions.gutterMd),
                              itemBuilder: (context, index) {
                                final option = gtfsOptions[index];
                                return OfflineBusRouteCard(
                                  option: option,
                                  onViewStops: () => _showStopsSheet(context, option),
                                  onTap: () => _startGtfsNavigation(option),
                                );
                              },
                            ))
                  : (routes.isEmpty
                      ? EmptyState(
                          icon: Icons.directions_bus_outlined,
                          title: 'No routes to ${widget.destination}',
                          subtitle:
                              'No buses found for "${widget.destination}". Try searching Kashmere Gate, Rohini, or Azadpur.',
                          actionLabel: 'View Routes to Kashmere Gate',
                          onAction: () => context.pushReplacement(
                            RoutePaths.routeResults,
                            extra: 'Kashmere Gate',
                          ),
                        )
                      : ListView.separated(
                          itemCount: routes.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final route = routes[index];
                            final saved = favourites.isRouteSaved(route.id);
                            return RouteCard(
                              route: route,
                              isSaved: saved,
                              onToggleSave: () {
                                final added = favourites.toggleRoute(route.id);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      added
                                          ? 'Saved Bus ${route.busNumber} to My Favourites.'
                                          : 'Removed Bus ${route.busNumber} from My Favourites.',
                                    ),
                                  ),
                                );
                              },
                              onTap: () => context.push(
                                RoutePaths.busDetails,
                                extra: route,
                              ),
                            );
                          },
                        )),
            ),
            if (!gtfsActive && routes.isNotEmpty)
              Container(
                decoration: const BoxDecoration(
                  color: AppColors.white,
                  border: Border(
                    top: BorderSide(color: AppColors.outlineVariant),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(
                  AppDimensions.gutterLg,
                  AppDimensions.gutterMd,
                  AppDimensions.gutterLg,
                  AppDimensions.gutterLg,
                ),
                child: SecondaryButton(
                  key: const Key('view_on_map_button'),
                  label: AppStrings.tr('viewOnMap', lang),
                  icon: Icons.location_on,
                  onPressed: () {
                    context.go(RoutePaths.map, extra: routes.first);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
