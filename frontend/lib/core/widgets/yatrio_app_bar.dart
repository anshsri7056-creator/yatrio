import 'package:material_ui/material_ui.dart';

import '../constants/app_colors.dart';
import '../constants/app_dimensions.dart';
import '../theme/app_text_styles.dart';

/// Royal cobalt top app bar used across standard Yatrio screens.
class YatrioAppBar extends StatelessWidget implements PreferredSizeWidget {
  const YatrioAppBar({
    super.key,
    required this.title,
    this.leading,
    this.actions,
    this.titleStyle,
    this.showBackButton = false,
    this.onBackPressed,
  });

  final String title;
  final Widget? leading;
  final List<Widget>? actions;
  final TextStyle? titleStyle;
  final bool showBackButton;
  final VoidCallback? onBackPressed;

  @override
  Size get preferredSize => const Size.fromHeight(AppDimensions.appBarHeight);

  @override
  Widget build(BuildContext context) {
    Widget? resolvedLeading = leading;
    if (resolvedLeading == null && showBackButton) {
      resolvedLeading = IconButton(
        icon: const Icon(Icons.arrow_back),
        tooltip: 'Back',
        onPressed: onBackPressed ?? () => Navigator.of(context).maybePop(),
      );
    }

    return AppBar(
      backgroundColor: AppColors.royalCobalt,
      foregroundColor: AppColors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: AppDimensions.appBarHeight,
      automaticallyImplyLeading: false,
      leading: resolvedLeading,
      titleSpacing: resolvedLeading == null ? AppDimensions.gutterLg : 4,
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style:
            titleStyle ??
            AppTextStyles.titleLg.copyWith(color: AppColors.white),
      ),
      actions: actions,
    );
  }
}
