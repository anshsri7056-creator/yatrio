import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../data/models/location_model.dart';

/// Rounded destination search field backed by Nominatim geocoding and offline cache.
class DestinationSearchField extends StatelessWidget {
  const DestinationSearchField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.hintText,
    required this.suggestions,
    required this.showSuggestions,
    required this.onChanged,
    required this.onSubmitted,
    required this.onSuggestionSelected,
    required this.onClear,
    this.isLoading = false,
    this.errorMessage,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hintText;
  final List<LocationModel> suggestions;
  final bool showSuggestions;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final ValueChanged<LocationModel> onSuggestionSelected;
  final VoidCallback onClear;
  final bool isLoading;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    final query = controller.text.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('home_search_field'),
          controller: controller,
          focusNode: focusNode,
          textInputAction: TextInputAction.search,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          decoration: InputDecoration(
            hintText: hintText,
            prefixIcon: IconButton(
              tooltip: 'Search routes',
              icon: const Icon(Icons.search, color: AppColors.secondaryText),
              onPressed: () => onSubmitted(controller.text),
            ),
            suffixIcon: isLoading
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : (query.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: onClear,
                      )
                    : null),
          ),
        ),
        if (showSuggestions) ...[
          const SizedBox(height: AppDimensions.gutterXs),
          Material(
            color: AppColors.white,
            elevation: 4,
            borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
            clipBehavior: Clip.antiAlias,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                border: Border.all(color: AppColors.outlineVariant),
              ),
              constraints: const BoxConstraints(maxHeight: 240),
              child: suggestions.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(AppDimensions.gutterLg),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.search_off,
                            size: 20,
                            color: AppColors.secondaryText,
                          ),
                          const SizedBox(width: AppDimensions.gutterSm),
                          Expanded(
                            child: Text(
                              errorMessage ??
                                  (query.length < 3
                                      ? 'Type at least 3 characters to search OpenStreetMap.'
                                      : 'No places found for "$query".'),
                              style: AppTextStyles.bodySm,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      itemCount: suggestions.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final place = suggestions[index];
                        return ListTile(
                          key: Key('search_suggestion_${place.osmId}_$index'),
                          dense: true,
                          leading: const Icon(
                            Icons.location_on,
                            color: AppColors.royalCobalt,
                            size: 20,
                          ),
                          title: Text(place.shortName, style: AppTextStyles.titleSm),
                          subtitle: Text(
                            place.addressLine.isNotEmpty
                                ? place.addressLine
                                : place.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodySm,
                          ),
                          trailing: Icon(
                            place.isCached ? Icons.offline_pin : Icons.north_west,
                            size: 16,
                            color: place.isCached
                                ? AppColors.amber
                                : AppColors.outline,
                          ),
                          onTap: () => onSuggestionSelected(place),
                        );
                      },
                    ),
            ),
          ),
        ],
      ],
    );
  }
}
