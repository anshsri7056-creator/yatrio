import 'package:material_ui/material_ui.dart';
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
import '../../../state/app_state.dart';
import '../../../state/favourites_state.dart';

/// My Favourites screen with synchronized Stops and Routes tabs.
class FavouritesScreen extends StatefulWidget {
  const FavouritesScreen({super.key});

  @override
  State<FavouritesScreen> createState() => _FavouritesScreenState();
}

class _FavouritesScreenState extends State<FavouritesScreen> {
  int _selectedTab = 0;

  void _openSaveRouteSheet() {
    final repo = context.read<TransitRepository>();
    final allRoutes = repo.getAllRoutes();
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
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.85,
          builder: (_, scrollController) {
            return Consumer<FavouritesState>(
              builder: (_, favs, _) {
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
                            Icons.bookmark_add,
                            color: AppColors.royalCobalt,
                          ),
                          const SizedBox(width: AppDimensions.gutterSm),
                          Text(
                            'Choose a Route to Save',
                            style: AppTextStyles.titleMd,
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Expanded(
                      child: ListView.separated(
                        controller: scrollController,
                        itemCount: allRoutes.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (_, index) {
                          final route = allRoutes[index];
                          final saved = favs.isRouteSaved(route.id);
                          return ListTile(
                            leading: const Icon(
                              Icons.directions_bus,
                              color: AppColors.royalCobalt,
                            ),
                            title: Text(
                              'Bus ${route.busNumber} • ${route.boardingStopName} → ${route.destinationStopName}',
                              style: AppTextStyles.titleSm,
                            ),
                            subtitle: Text(
                              '${route.durationMinutes} min • ${route.stopCount} stops',
                              style: AppTextStyles.bodySm,
                            ),
                            trailing: Icon(
                              saved ? Icons.favorite : Icons.favorite_border,
                              color: saved
                                  ? AppColors.coral
                                  : AppColors.outline,
                            ),
                            onTap: () {
                              favs.toggleRoute(route.id);
                              setState(() => _selectedTab = 1);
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
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.select<AppState, String>((s) => s.languageCode);
    final favs = context.watch<FavouritesState>();
    final repo = context.read<TransitRepository>();

    final savedStops = favs.savedStopIds
        .map(repo.getStopById)
        .whereType<dynamic>()
        .toList();
    final savedRoutes = favs.savedRouteIds
        .map(repo.getRouteById)
        .whereType<dynamic>()
        .toList();

    final tabs = [AppStrings.tr('stopsTab', lang), 'Routes'];

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: YatrioAppBar(
        title: AppStrings.tr('myFavourites', lang),
        showBackButton: true,
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Container(
              decoration: const BoxDecoration(
                color: AppColors.white,
                border: Border(
                  bottom: BorderSide(color: AppColors.outlineVariant),
                ),
              ),
              child: Row(
                children: List.generate(tabs.length, (index) {
                  final selected = _selectedTab == index;
                  return Expanded(
                    child: InkWell(
                      key: Key('favourites_tab_$index'),
                      onTap: () => setState(() => _selectedTab = index),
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
              child: _selectedTab == 0
                  ? (savedStops.isEmpty
                        ? EmptyState(
                            icon: Icons.location_off_outlined,
                            title: 'No favourite stops yet',
                            subtitle: 'Your saved Delhi stops will appear here for one-tap route lookup.',
                            actionLabel: 'Browse Routes',
                            onAction: () => context.push(
                              RoutePaths.routeResults,
                              extra: 'Kashmere Gate',
                            ),
                          )
                        : ListView.separated(
                            itemCount: savedStops.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final stop = savedStops[index];
                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: AppDimensions.gutterLg,
                                  vertical: AppDimensions.gutterSm,
                                ),
                                leading: const Icon(
                                  Icons.location_on,
                                  color: AppColors.royalCobalt,
                                ),
                                title: Text(
                                  stop.name,
                                  style: AppTextStyles.titleMd,
                                ),
                                trailing: IconButton(
                                  tooltip: 'Remove favourite stop',
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: AppColors.outline,
                                    size: 20,
                                  ),
                                  onPressed: () => favs.removeStop(stop.id),
                                ),
                                onTap: () => context.push(
                                  RoutePaths.routeResults,
                                  extra: stop.name,
                                ),
                              );
                            },
                          ))
                  : (savedRoutes.isEmpty
                        ? EmptyState(
                            icon: Icons.directions_bus_outlined,
                            title: 'No saved routes yet',
                            subtitle: 'Tap Save Route below or bookmark any route from Bus Details.',
                            actionLabel: 'Save a Route',
                            onAction: _openSaveRouteSheet,
                          )
                        : ListView.separated(
                            itemCount: savedRoutes.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final route = savedRoutes[index];
                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: AppDimensions.gutterLg,
                                  vertical: AppDimensions.gutterSm,
                                ),
                                leading: const Icon(
                                  Icons.directions_bus,
                                  color: AppColors.royalCobalt,
                                ),
                                title: Text(
                                  'Bus ${route.busNumber} • ${route.boardingStopName} → ${route.destinationStopName}',
                                  style: AppTextStyles.titleSm,
                                ),
                                subtitle: Text(
                                  '${route.durationMinutes} min • ${route.stopCount} stops',
                                  style: AppTextStyles.bodySm,
                                ),
                                trailing: IconButton(
                                  tooltip: 'Remove saved route',
                                  icon: const Icon(
                                    Icons.favorite,
                                    color: AppColors.coral,
                                    size: 20,
                                  ),
                                  onPressed: () => favs.removeRoute(route.id),
                                ),
                                onTap: () => context.push(
                                  RoutePaths.busDetails,
                                  extra: route,
                                ),
                              );
                            },
                          )),
            ),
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
                key: const Key('favourites_save_route_button'),
                label: AppStrings.tr('saveRoute', lang),
                icon: Icons.location_on,
                onPressed: _openSaveRouteSheet,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
