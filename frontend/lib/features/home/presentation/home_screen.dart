import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/routing/route_names.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_drawer.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../core/widgets/yatrio_app_bar.dart';
import '../../../data/models/location_model.dart';
import '../../../state/app_state.dart';
import '../../../state/location_provider.dart';
import '../../../state/map_provider.dart';
import '../../../state/route_provider.dart';
import '../../offline_transit/providers/transit_provider.dart';
import '../../offline_transit/widgets/offline_status_indicator.dart';
import '../../search/providers/search_provider.dart';
import '../../search/widgets/location_search_field.dart';
import '../../search/widgets/recent_searches.dart';
import '../../search/widgets/stop_suggestion_list.dart';
import 'widgets/destination_search_field.dart';
import 'widgets/quick_access_card.dart';

/// Main Home / Search dashboard matching the Stitch layout and interactions.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();
  final _fromController = TextEditingController();
  final _toController = TextEditingController();
  final _fromFocusNode = FocusNode();
  final _toFocusNode = FocusNode();

  bool _showSuggestions = false;

  @override
  void initState() {
    super.initState();
    _searchFocusNode.addListener(_handleFocusChange);
  }

  void _handleFocusChange() {
    if (!mounted) return;
    setState(() {
      _showSuggestions =
          _searchFocusNode.hasFocus || _searchController.text.trim().isNotEmpty;
    });
  }

  @override
  void dispose() {
    _searchFocusNode.removeListener(_handleFocusChange);
    _searchFocusNode.dispose();
    _searchController.dispose();
    _fromFocusNode.dispose();
    _toFocusNode.dispose();
    _fromController.dispose();
    _toController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    final appState = context.read<AppState>();
    final transitProvider = context.read<TransitProvider>();
    if (transitProvider.isCitySupportedByGtfs(appState.selectedCityId)) {
      transitProvider.searchStops(value);
    } else {
      context.read<LocationProvider>().searchPlacesDebounced(value);
    }
    setState(() {
      _showSuggestions = value.trim().isNotEmpty;
    });
  }

  Future<void> _onSearchSubmitted(String rawQuery) async {
    final query = rawQuery.trim();
    if (query.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter any city, locality, or landmark to search.'),
        ),
      );
      return;
    }

    final results = await context.read<LocationProvider>().searchPlacesNow(query);
    if (!mounted) return;
    if (results.isEmpty) {
      setState(() => _showSuggestions = true);
      return;
    }
    await _onSuggestionSelected(results.first);
  }

  Future<void> _onSuggestionSelected(LocationModel place) async {
    _searchController.text = place.shortName;
    _searchFocusNode.unfocus();
    setState(() => _showSuggestions = false);

    final locProvider = context.read<LocationProvider>();
    final routeProvider = context.read<RouteProvider>();
    final origin =
        locProvider.currentCoordinates ?? await locProvider.detectCurrentLocation();
    if (!mounted) return;

    if (origin != null) {
      await routeProvider.setDestinationAndCalculateRoute(
        origin: origin,
        destination: place,
      );
    }
    if (mounted) {
      context.go(RoutePaths.map);
    }
  }

  Future<void> _openNearbyStopsSheet() async {
    final locProvider = context.read<LocationProvider>();
    final mapProvider = context.read<MapProvider>();
    final coords =
        locProvider.currentCoordinates ?? await locProvider.detectCurrentLocation();
    if (coords != null) {
      await mapProvider.loadNearbyBusStops(coords);
    }
    if (!mounted) return;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusXl),
        ),
      ),
      builder: (sheetContext) {
        final nearby = mapProvider.nearbyStops;
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.58,
          minChildSize: 0.4,
          maxChildSize: 0.85,
          builder: (_, scrollController) {
            return Column(
              children: [
                const SizedBox(height: AppDimensions.gutterSm),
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
                      const Icon(
                        Icons.location_on,
                        color: AppColors.royalCobalt,
                      ),
                      const SizedBox(width: AppDimensions.gutterSm),
                      Expanded(
                        child: Text(
                          'Nearby OSM Bus Stops',
                          style: AppTextStyles.titleMd,
                        ),
                      ),
                      StatusChip(
                        label: '${nearby.length} Found',
                        backgroundColor: AppColors.iceBlue,
                        textColor: AppColors.royalCobalt,
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: nearby.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(AppDimensions.gutterLg),
                            child: Text(
                              locProvider.locationError ??
                                  mapProvider.stopsError ??
                                  'No mapped bus stops found nearby.',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.bodySm,
                            ),
                          ),
                        )
                      : ListView.separated(
                          controller: scrollController,
                          itemCount: nearby.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (_, index) {
                            final stop = nearby[index];
                            final dist = stop.distanceMeters != null
                                ? Formatters.distanceMeters(
                                    stop.distanceMeters!.round(),
                                  )
                                : '';
                            return ListTile(
                              leading: const CircleAvatar(
                                backgroundColor: AppColors.iceBlue,
                                child: Icon(
                                  Icons.directions_bus,
                                  color: AppColors.royalCobalt,
                                  size: 20,
                                ),
                              ),
                              title: Text(stop.name, style: AppTextStyles.titleSm),
                              subtitle: Text(
                                stop.stopCategory.replaceAll('_', ' '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.bodySm,
                              ),
                              trailing: Text(
                                dist,
                                style: AppTextStyles.monoMd.copyWith(
                                  color: AppColors.royalCobalt,
                                ),
                              ),
                              onTap: () {
                                Navigator.pop(sheetContext);
                                mapProvider.selectStop(stop);
                                context.go(RoutePaths.map);
                              },
                            );
                          },
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _openNotificationsSheet(AppState appState) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusXl),
        ),
      ),
      builder: (sheetContext) {
        final items = appState.demoNotifications;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.gutterLg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.notifications_active,
                      color: AppColors.royalCobalt,
                    ),
                    const SizedBox(width: AppDimensions.gutterSm),
                    Expanded(
                      child: Text(
                        'Transit Alerts & Updates',
                        style: AppTextStyles.titleMd,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close notifications',
                      onPressed: () => Navigator.pop(sheetContext),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const Divider(),
                ...items.map(
                  (item) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.iceBlue,
                      child: Icon(
                        Icons.directions_bus,
                        color: AppColors.royalCobalt,
                        size: 18,
                      ),
                    ),
                    title: Text(item.title, style: AppTextStyles.titleSm),
                    subtitle: Text(item.body, style: AppTextStyles.bodySm),
                    trailing: Text(item.time, style: AppTextStyles.labelSm),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _toggleOfflineMaps(AppState appState) {
    final wasDownloaded = appState.offlineMapsDownloaded;
    appState.toggleDownloadMaps();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          wasDownloaded
              ? 'Removed local Delhi map cache.'
              : 'Preparing offline Delhi map cache...',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final locProvider = context.watch<LocationProvider>();
    final transitProvider = context.watch<TransitProvider>();
    final gtfsActive =
        transitProvider.isCitySupportedByGtfs(appState.selectedCityId);
    final lang = appState.languageCode;
    final user = appState.currentUser;

    final greeting = user.isGuest
        ? AppStrings.tr('helloTraveller', lang)
        : '${AppStrings.tr('helloUserPrefix', lang)} ${user.name}!';

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.mistSurface,
      drawer: const AppDrawer(),
      appBar: YatrioAppBar(
        title: AppStrings.tr('appName', lang),
        titleStyle: AppTextStyles.headlineMd.copyWith(color: AppColors.white),
        leading: IconButton(
          key: const Key('home_menu_button'),
          tooltip: 'Open menu',
          icon: const Icon(Icons.menu),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
        actions: [
          IconButton(
            key: const Key('home_notifications_button'),
            tooltip: 'Notifications',
            icon: const Icon(Icons.notifications),
            onPressed: () => _openNotificationsSheet(appState),
          ),
        ],
      ),
      body: GestureDetector(
        onTap: () {
          if (_searchFocusNode.hasFocus) {
            _searchFocusNode.unfocus();
          }
        },
        child: ListView(
          padding: const EdgeInsets.all(AppDimensions.gutterLg),
          children: [
            Text(greeting, style: AppTextStyles.headlineMd),
            const SizedBox(height: AppDimensions.gutterXs),
            Text(
              AppStrings.tr('whereToGo', lang),
              style: AppTextStyles.bodyMd.copyWith(
                color: AppColors.secondaryText,
              ),
            ),
            const SizedBox(height: AppDimensions.gutterLg),
            if (gtfsActive) ...[
              OfflineStatusIndicator(
                metadata: transitProvider.metadata,
                errorMessage: transitProvider.databaseError,
              ),
              const SizedBox(height: AppDimensions.gutterSm),
              Builder(
                builder: (context) {
                  final search = context.watch<SearchProvider>();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      LocationSearchField(
                        fromController: _fromController,
                        toController: _toController,
                        fromFocusNode: _fromFocusNode,
                        toFocusNode: _toFocusNode,
                        usingCurrentLocation: search.usingCurrentLocationForFrom,
                        onFromChanged: (v) =>
                            search.onQueryChanged(v, SearchFieldTarget.from),
                        onToChanged: (v) =>
                            search.onQueryChanged(v, SearchFieldTarget.to),
                        onClearFrom: () {
                          _fromController.clear();
                          search.clearFrom();
                        },
                        onClearTo: () {
                          _toController.clear();
                          search.clearTo();
                        },
                        onSwap: () {
                          final tmp = _fromController.text;
                          _fromController.text = _toController.text;
                          _toController.text = tmp;
                          search.swapStops();
                        },
                        onUseCurrentLocation: () async {
                          final coords = locProvider.currentCoordinates ??
                              await locProvider.detectCurrentLocation();
                          if (!context.mounted) return;
                          if (coords == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'GPS unavailable. Please select a starting bus stop.',
                                ),
                              ),
                            );
                            return;
                          }
                          _fromController.clear();
                          search.useCurrentLocationAsFrom(coords);
                        },
                      ),
                      const SizedBox(height: AppDimensions.gutterSm),
                      StopSuggestionList(
                        result: search.suggestions,
                        isLoading: search.isSearchingStops,
                        onStopSelected: (stop) async {
                          final target = search.activeTarget;
                          if (target == SearchFieldTarget.from) {
                            _fromController.text = stop.stopName;
                            _fromFocusNode.unfocus();
                          } else {
                            _toController.text = stop.stopName;
                            _toFocusNode.unfocus();
                          }
                          await search.selectStop(stop, target: target);
                        },
                        onRouteSelected: (route) {
                          search.clearSuggestions();
                          context.push(
                            RoutePaths.routeResults,
                            extra: route.routeShortName,
                          );
                        },
                      ),
                      if (search.validationError != null) ...[
                        const SizedBox(height: AppDimensions.gutterXs),
                        Text(
                          search.validationError!,
                          style: AppTextStyles.bodySm.copyWith(
                            color: AppColors.coral,
                          ),
                        ),
                      ],
                      const SizedBox(height: AppDimensions.gutterSm),
                      FilledButton.icon(
                        key: const Key('find_gtfs_routes_btn'),
                        onPressed: search.isPlanningJourneys
                            ? null
                            : () async {
                                await search.findJourneys();
                                if (!context.mounted) return;
                                if (search.validationError != null) return;
                                final destName =
                                    search.toStop?.stopName ?? 'Delhi';
                                context.push(
                                  RoutePaths.routeResults,
                                  extra: destName,
                                );
                              },
                        icon: const Icon(Icons.directions_bus_rounded),
                        label: const Text('Find Bus Routes'),
                      ),
                      const SizedBox(height: AppDimensions.gutterSm),
                      RecentSearches(
                        stops: search.recentStops,
                        onSelected: (stop) async {
                          _toController.text = stop.stopName;
                          await search.selectStop(
                            stop,
                            target: SearchFieldTarget.to,
                          );
                        },
                      ),
                    ],
                  );
                },
              ),
            ] else
              DestinationSearchField(
                controller: _searchController,
                focusNode: _searchFocusNode,
                hintText: AppStrings.tr('searchHint', lang),
                suggestions: locProvider.searchResults,
                showSuggestions: _showSuggestions,
                isLoading: locProvider.isSearching,
                errorMessage: locProvider.searchError,
                onChanged: _onSearchChanged,
                onSubmitted: _onSearchSubmitted,
                onSuggestionSelected: _onSuggestionSelected,
                onClear: () {
                  _searchController.clear();
                  locProvider.clearSearch();
                  setState(() => _showSuggestions = false);
                },
              ),
            const SizedBox(height: AppDimensions.gutterLg),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _PrimaryToolTile(
                    key: const Key('home_nearby_stops_tile'),
                    label: AppStrings.tr('nearbyStops', lang),
                    icon: Icons.location_on,
                    circleColor: AppColors.royalCobalt,
                    iconColor: AppColors.white,
                    onTap: _openNearbyStopsSheet,
                  ),
                ),
                const SizedBox(width: AppDimensions.gutterMd),
                Expanded(
                  child: _PrimaryToolTile(
                    key: const Key('home_popular_routes_tile'),
                    label: AppStrings.tr('popularRoutes', lang),
                    icon: Icons.route,
                    circleColor: AppColors.white,
                    iconColor: AppColors.royalCobalt,
                    hasCircleBorder: true,
                    onTap: () => context.push(
                      RoutePaths.routeResults,
                      extra: 'Kashmere Gate',
                    ),
                  ),
                ),
                const SizedBox(width: AppDimensions.gutterMd),
                Expanded(
                  child: _PrimaryToolTile(
                    key: const Key('home_download_maps_tile'),
                    label: appState.offlineMapsDownloaded
                        ? AppStrings.tr('mapsDownloaded', lang)
                        : AppStrings.tr('downloadMaps', lang),
                    icon: appState.offlineMapsDownloaded
                        ? Icons.offline_pin
                        : Icons.download,
                    circleColor: AppColors.teal,
                    iconColor: AppColors.white,
                    progress: appState.isDownloadingMaps
                        ? appState.downloadProgress
                        : null,
                    onTap: () => _toggleOfflineMaps(appState),
                  ),
                ),
              ],
            ),
            if (appState.offlineMapsDownloaded) ...[
              const SizedBox(height: AppDimensions.gutterSm),
              const Align(
                alignment: Alignment.centerLeft,
                child: StatusChip(
                  label: 'Delhi offline maps cached locally',
                  backgroundColor: AppColors.tealContainer,
                  textColor: AppColors.teal,
                  icon: Icons.check_circle_outline,
                ),
              ),
            ],
            const SizedBox(height: AppDimensions.gutterLg),
            Text(
              AppStrings.tr('quickAccess', lang),
              style: AppTextStyles.titleMd,
            ),
            const SizedBox(height: AppDimensions.gutterMd),
            Row(
              children: [
                Expanded(
                  child: QuickAccessCard(
                    key: const Key('home_favourites_card'),
                    icon: Icons.favorite,
                    iconColor: AppColors.coral,
                    label: AppStrings.tr('myFavourites', lang),
                    onTap: () => context.push(RoutePaths.favourites),
                  ),
                ),
                const SizedBox(width: AppDimensions.gutterMd),
                Expanded(
                  child: QuickAccessCard(
                    key: const Key('home_live_buses_card'),
                    icon: Icons.directions_bus,
                    iconColor: AppColors.royalCobalt,
                    label: AppStrings.tr('liveBuses', lang),
                    onTap: () => context.push(RoutePaths.liveTracking),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PrimaryToolTile extends StatelessWidget {
  const _PrimaryToolTile({
    super.key,
    required this.label,
    required this.icon,
    required this.circleColor,
    required this.iconColor,
    required this.onTap,
    this.hasCircleBorder = false,
    this.progress,
  });

  final String label;
  final IconData icon;
  final Color circleColor;
  final Color iconColor;
  final VoidCallback onTap;
  final bool hasCircleBorder;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppDimensions.radiusLg);
    return DecoratedBox(
      decoration: BoxDecoration(color: AppColors.iceBlue, borderRadius: radius),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.gutterSm,
              vertical: AppDimensions.gutterMd,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: circleColor,
                    shape: BoxShape.circle,
                    border: hasCircleBorder
                        ? Border.all(color: AppColors.outlineVariant)
                        : null,
                  ),
                  child: progress != null
                      ? Padding(
                          padding: const EdgeInsets.all(10),
                          child: CircularProgressIndicator(
                            value: progress,
                            strokeWidth: 2.5,
                            color: AppColors.white,
                          ),
                        )
                      : Icon(icon, color: iconColor, size: 22),
                ),
                const SizedBox(height: AppDimensions.gutterSm),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleSm.copyWith(fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
