import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/status_chip.dart';
import '../../offline_transit/models/route_model.dart';
import '../../offline_transit/models/stop_model.dart';
import '../services/stop_autocomplete_service.dart';

/// Displays offline GTFS stop & route autocomplete suggestions with matched-text
/// highlighting, distinct type badges, and a helpful empty state.
class StopSuggestionList extends StatelessWidget {
  const StopSuggestionList({
    super.key,
    required this.result,
    required this.isLoading,
    required this.onStopSelected,
    this.onRouteSelected,
  });

  final AutocompleteResult result;
  final bool isLoading;
  final ValueChanged<GtfsStopModel> onStopSelected;
  final ValueChanged<GtfsRouteModel>? onRouteSelected;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.all(AppDimensions.gutterMd),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }

    if (result.query.length < 2) {
      return const SizedBox.shrink();
    }

    if (result.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(AppDimensions.gutterMd),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          border: Border.all(color: AppColors.outlineVariant),
        ),
        child: Text(
          'No Delhi bus stops or routes matched "${result.query}".',
          style: AppTextStyles.bodySm.copyWith(color: AppColors.secondaryText),
        ),
      );
    }

    return Container(
      constraints: const BoxConstraints(maxHeight: 300),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: AppColors.outlineVariant),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: ListView(
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        children: [
          ...result.stops.map(
            (stop) => ListTile(
              dense: true,
              leading: const CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.iceBlue,
                child: Icon(
                  Icons.directions_bus,
                  size: 16,
                  color: AppColors.royalCobalt,
                ),
              ),
              title: _HighlightedText(
                text: stop.stopName,
                query: result.query,
              ),
              subtitle: const Text('Bus Stop · Delhi'),
              trailing: const StatusChip(
                label: 'Bus Stop',
                backgroundColor: AppColors.iceBlue,
                textColor: AppColors.royalCobalt,
              ),
              onTap: () => onStopSelected(stop),
            ),
          ),
          if (onRouteSelected != null)
            ...result.routes.map(
              (route) => ListTile(
                dense: true,
                leading: const CircleAvatar(
                  radius: 16,
                  backgroundColor: AppColors.tealContainer,
                  child: Icon(
                    Icons.route,
                    size: 16,
                    color: AppColors.teal,
                  ),
                ),
                title: _HighlightedText(
                  text: '${route.routeShortName} — ${route.routeLongName}',
                  query: result.query,
                ),
                subtitle: Text(
                  route.routeDesc.isNotEmpty
                      ? route.routeDesc
                      : 'Delhi Bus Route',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const StatusChip(
                  label: 'Bus Route',
                  backgroundColor: AppColors.tealContainer,
                  textColor: AppColors.teal,
                ),
                onTap: () => onRouteSelected!(route),
              ),
            ),
        ],
      ),
    );
  }
}

class _HighlightedText extends StatelessWidget {
  const _HighlightedText({
    required this.text,
    required this.query,
  });

  final String text;
  final String query;

  @override
  Widget build(BuildContext context) {
    final lowerText = text.toLowerCase();
    final lowerQuery = query.trim().toLowerCase();
    final idx = lowerQuery.isEmpty ? -1 : lowerText.indexOf(lowerQuery);
    if (idx < 0) {
      return Text(
        text,
        style: AppTextStyles.titleSm,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }

    return Text.rich(
      TextSpan(
        style: AppTextStyles.titleSm,
        children: [
          if (idx > 0) TextSpan(text: text.substring(0, idx)),
          TextSpan(
            text: text.substring(idx, idx + lowerQuery.length),
            style: AppTextStyles.titleSm.copyWith(
              color: AppColors.royalCobalt,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (idx + lowerQuery.length < text.length)
            TextSpan(text: text.substring(idx + lowerQuery.length)),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
