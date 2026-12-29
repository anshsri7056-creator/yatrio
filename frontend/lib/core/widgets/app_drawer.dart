import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/voice_assistant_provider.dart';
import '../../state/app_state.dart';
import '../constants/app_colors.dart';
import '../constants/app_dimensions.dart';
import '../constants/app_strings.dart';
import '../routing/route_names.dart';
import '../theme/app_text_styles.dart';
import 'yatrio_logo.dart';

/// Slide-out navigation drawer reachable from the Home header menu button.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final lang = appState.languageCode;
    final user = appState.currentUser;

    return Drawer(
      backgroundColor: AppColors.white,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppDimensions.gutterLg),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.deepNavy, AppColors.royalCobalt],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const YatrioLogo(size: 44, withCircleBackdrop: true),
                      const SizedBox(width: AppDimensions.gutterMd),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppStrings.tr('appName', lang),
                              style: AppTextStyles.headlineMd.copyWith(
                                color: AppColors.white,
                              ),
                            ),
                            Text(
                              'Delhi NCR, India',
                              style: AppTextStyles.bodySm.copyWith(
                                color: AppColors.onPrimaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.gutterLg),
                  Text(
                    user.isGuest ? 'Guest Traveller' : user.name,
                    style: AppTextStyles.titleMd.copyWith(
                      color: AppColors.white,
                    ),
                  ),
                  Text(
                    user.isGuest
                        ? 'Local demo mode • Sign in to personalize'
                        : user.email,
                    style: AppTextStyles.bodySm.copyWith(
                      color: AppColors.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  vertical: AppDimensions.gutterSm,
                ),
                children: [
                  _DrawerItem(
                    icon: Icons.home_outlined,
                    title: AppStrings.tr('navHome', lang),
                    onTap: () {
                      Navigator.pop(context);
                      context.go(RoutePaths.home);
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.favorite_outline,
                    title: AppStrings.tr('myFavourites', lang),
                    onTap: () {
                      Navigator.pop(context);
                      context.push(RoutePaths.favourites);
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.directions_bus_outlined,
                    title: AppStrings.tr('liveBuses', lang),
                    onTap: () {
                      Navigator.pop(context);
                      context.push(RoutePaths.liveTracking);
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.mic_none,
                    title: 'Sathi ${AppStrings.tr('voiceAssistant', lang)}',
                    onTap: () {
                      Navigator.pop(context);
                      context.read<VoiceAssistantProvider>().openPanel();
                    },
                  ),
                  const Divider(height: 16),
                  if (user.isGuest) ...[
                    _DrawerItem(
                      icon: Icons.login,
                      title: AppStrings.tr('signIn', lang),
                      onTap: () {
                        Navigator.pop(context);
                        context.push(RoutePaths.signIn);
                      },
                    ),
                    _DrawerItem(
                      icon: Icons.person_add_outlined,
                      title: AppStrings.tr('signUp', lang),
                      onTap: () {
                        Navigator.pop(context);
                        context.push(RoutePaths.signUp);
                      },
                    ),
                  ] else
                    _DrawerItem(
                      icon: Icons.logout,
                      title: 'Sign Out (Demo)',
                      onTap: () async {
                        Navigator.pop(context);
                        await appState.signOutDemo();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Returned to Guest Traveller mode.',
                              ),
                            ),
                          );
                        }
                      },
                    ),
                  _DrawerItem(
                    icon: Icons.settings_outlined,
                    title: AppStrings.tr('settings', lang),
                    onTap: () {
                      Navigator.pop(context);
                      context.go(RoutePaths.settings);
                    },
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppDimensions.gutterLg),
              child: Text(
                AppStrings.tr('demoDisclaimer', lang),
                textAlign: TextAlign.center,
                style: AppTextStyles.bodySm,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.royalCobalt),
      title: Text(title, style: AppTextStyles.titleSm),
      onTap: onTap,
    );
  }
}
