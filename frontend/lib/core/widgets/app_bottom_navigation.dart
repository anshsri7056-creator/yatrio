import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../state/app_state.dart';
import '../constants/app_colors.dart';
import '../constants/app_dimensions.dart';
import '../constants/app_strings.dart';
import '../theme/app_text_styles.dart';

/// Four-destination bottom navigation bar pinned at the bottom of the app shell.
class AppBottomNavigation extends StatelessWidget {
  const AppBottomNavigation({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onDestinationTap(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.select<AppState, String>((s) => s.languageCode);

    final items = [
      (
        icon: Icons.home_outlined,
        activeIcon: Icons.home,
        label: AppStrings.tr('navHome', lang),
      ),
      (
        icon: Icons.map_outlined,
        activeIcon: Icons.map,
        label: AppStrings.tr('navMap', lang),
      ),
      (
        icon: Icons.confirmation_number_outlined,
        activeIcon: Icons.confirmation_number,
        label: AppStrings.tr('navMyJourney', lang),
      ),
      (
        icon: Icons.settings_outlined,
        activeIcon: Icons.settings,
        label: AppStrings.tr('navSettings', lang),
      ),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: AppDimensions.bottomNavHeight,
          child: Row(
            children: List.generate(items.length, (index) {
              final item = items[index];
              final isSelected = navigationShell.currentIndex == index;
              final color = isSelected
                  ? AppColors.royalCobalt
                  : AppColors.secondaryText;

              return Expanded(
                child: Semantics(
                  button: true,
                  selected: isSelected,
                  label: item.label,
                  child: InkWell(
                    key: Key('bottom_nav_$index'),
                    onTap: () => _onDestinationTap(index),
                    child: AnimatedContainer(
                      duration: AppDimensions.stateChangeDuration,
                      padding: const EdgeInsets.symmetric(
                        vertical: AppDimensions.gutterSm,
                        horizontal: AppDimensions.gutterXs,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isSelected ? item.activeIcon : item.icon,
                            size: 22,
                            color: color,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            item.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.labelSm.copyWith(
                              color: color,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
