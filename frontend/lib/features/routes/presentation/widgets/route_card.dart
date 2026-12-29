import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../data/models/bus_route.dart';
import '../../../../state/app_state.dart';

/// Interactive route list row matching the Stitch Bus Route Results layout.
class RouteCard extends StatelessWidget {
  const RouteCard({
    super.key,
    required this.route,
    required this.onTap,
    this.isSaved = false,
    this.onToggleSave,
  });

  final BusRoute route;
  final VoidCallback onTap;
  final bool isSaved;
  final VoidCallback? onToggleSave;

  @override
  Widget build(BuildContext context) {
    final lang = context.select<AppState, String>((s) => s.languageCode);

    return InkWell(
      key: Key('route_card_${route.id}'),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.gutterLg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Icon(
                Icons.directions_bus,
                color: AppColors.royalCobalt,
                size: 32,
              ),
            ),
            const SizedBox(width: AppDimensions.gutterMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        route.busNumber,
                        style: AppTextStyles.monoRouteCode.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            Formatters.etaMinutes(route.durationMinutes),
                            style: AppTextStyles.titleMd.copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          if (onToggleSave != null) ...[
                            const SizedBox(width: AppDimensions.gutterXs),
                            IconButton(
                              constraints: const BoxConstraints(
                                minWidth: 32,
                                minHeight: 32,
                              ),
                              padding: EdgeInsets.zero,
                              tooltip: isSaved
                                  ? 'Remove saved route'
                                  : 'Save route',
                              icon: Icon(
                                isSaved
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                size: 20,
                                color: isSaved
                                    ? AppColors.coral
                                    : AppColors.outline,
                              ),
                              onPressed: onToggleSave,
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${AppStrings.tr('board', lang)}: ${route.boardingStopName}',
                    style: AppTextStyles.bodyMd,
                  ),
                  Text(
                    '${AppStrings.tr('getOff', lang)}: ${route.destinationStopName}',
                    style: AppTextStyles.bodyMd,
                  ),
                  const SizedBox(height: AppDimensions.gutterXs),
                  Text(
                    '${route.stopCount} ${AppStrings.tr('stops', lang)} • ${Formatters.walkingDistanceKm(route.walkingDistanceKm)}',
                    style: AppTextStyles.bodySm,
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
