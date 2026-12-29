import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/yatrio_app_bar.dart';
import '../../../core/widgets/yatrio_logo.dart';
import '../../../state/app_state.dart';

/// Settings screen matching the Stitch list design with persisted local toggles.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _showLanguagePicker(BuildContext context, AppState appState) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusXl),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: AppDimensions.gutterMd),
              Text(
                'Select Language / भाषा चुनें',
                style: AppTextStyles.titleMd,
              ),
              const SizedBox(height: AppDimensions.gutterSm),
              ListTile(
                key: const Key('lang_option_en'),
                leading: const Icon(
                  Icons.language,
                  color: AppColors.royalCobalt,
                ),
                title: const Text('English'),
                trailing: appState.languageCode == 'en'
                    ? const Icon(Icons.check, color: AppColors.royalCobalt)
                    : null,
                onTap: () {
                  appState.setLanguage('en');
                  Navigator.pop(sheetContext);
                },
              ),
              ListTile(
                key: const Key('lang_option_hi'),
                leading: const Icon(
                  Icons.translate,
                  color: AppColors.royalCobalt,
                ),
                title: const Text('हिन्दी (Hindi)'),
                trailing: appState.languageCode == 'hi'
                    ? const Icon(Icons.check, color: AppColors.royalCobalt)
                    : null,
                onTap: () {
                  appState.setLanguage('hi');
                  Navigator.pop(sheetContext);
                },
              ),
              const SizedBox(height: AppDimensions.gutterMd),
            ],
          ),
        );
      },
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            const YatrioLogo(size: 32, withCircleBackdrop: true),
            const SizedBox(width: AppDimensions.gutterSm),
            const Text('About Yatrio'),
          ],
        ),
        content: const Text(
          'Yatrio — Version 1.0\n\n'
          'An offline-first bus navigation app for Delhi NCR powered by static GTFS transit data (DTC & DIMTS) and OpenStreetMap.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final lang = appState.languageCode;

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: YatrioAppBar(title: AppStrings.tr('settings', lang)),
      body: ListView(
        children: [
          _SettingsTile(
            key: const Key('settings_language_tile'),
            icon: Icons.language,
            title: AppStrings.tr('language', lang),
            subtitle: lang == 'hi' ? 'हिन्दी (Hindi)' : 'English / हिन्दी',
            trailing: const Icon(
              Icons.chevron_right,
              color: AppColors.secondaryText,
            ),
            onTap: () => _showLanguagePicker(context, appState),
          ),
          const Divider(height: 1),
          _SettingsTile(
            key: const Key('settings_download_maps_tile'),
            icon: Icons.download_for_offline,
            title: AppStrings.tr('downloadMapsBhopal', lang),
            subtitle: appState.isDownloadingMaps
                ? 'Downloading demo pack (${(appState.downloadProgress * 100).round()}%)...'
                : (appState.offlineMapsDownloaded
                      ? '(Delhi) • Downloaded'
                      : '(Delhi)'),
            trailing: appState.isDownloadingMaps
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    appState.offlineMapsDownloaded
                        ? Icons.check_circle
                        : Icons.chevron_right,
                    color: appState.offlineMapsDownloaded
                        ? AppColors.teal
                        : AppColors.secondaryText,
                  ),
            onTap: () {
              appState.toggleDownloadMaps();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    appState.offlineMapsDownloaded
                        ? 'Cleared local Delhi map cache.'
                        : 'Preparing offline Delhi maps...',
                  ),
                ),
              );
            },
          ),
          const Divider(height: 1),
          _SettingsTile(
            key: const Key('settings_notifications_tile'),
            icon: Icons.notifications,
            title: AppStrings.tr('notifications', lang),
            subtitle: AppStrings.tr('nextStopAlerts', lang),
            trailing: Switch.adaptive(
              value: appState.notificationsEnabled,
              activeTrackColor: AppColors.royalCobalt,
              onChanged: appState.setNotificationsEnabled,
            ),
            onTap: () => appState.setNotificationsEnabled(
              !appState.notificationsEnabled,
            ),
          ),
          const Divider(height: 1),
          _SettingsTile(
            key: const Key('settings_voice_tile'),
            icon: Icons.volume_up,
            title: AppStrings.tr('voiceAssistant', lang),
            subtitle: AppStrings.tr('sathi', lang),
            trailing: Switch.adaptive(
              value: appState.voiceAssistantEnabled,
              activeTrackColor: AppColors.royalCobalt,
              onChanged: appState.setVoiceAssistantEnabled,
            ),
            onTap: () => appState.setVoiceAssistantEnabled(
              !appState.voiceAssistantEnabled,
            ),
          ),
          const Divider(height: 1),
          _SettingsTile(
            key: const Key('settings_battery_tile'),
            icon: Icons.battery_charging_full,
            title: AppStrings.tr('batterySaver', lang),
            subtitle: appState.batterySaverEnabled
                ? AppStrings.tr('optimized', lang)
                : 'Standard',
            trailing: Switch.adaptive(
              value: appState.batterySaverEnabled,
              activeTrackColor: AppColors.royalCobalt,
              onChanged: appState.setBatterySaverEnabled,
            ),
            onTap: () =>
                appState.setBatterySaverEnabled(!appState.batterySaverEnabled),
          ),
          const Divider(height: 1),
          _SettingsTile(
            key: const Key('settings_about_tile'),
            icon: Icons.info,
            title: AppStrings.tr('aboutYatrio', lang),
            subtitle: AppStrings.tr('version1', lang),
            trailing: const Icon(
              Icons.chevron_right,
              color: AppColors.secondaryText,
            ),
            onTap: () => _showAboutDialog(context),
          ),
          const Divider(height: 1),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailing,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.gutterLg,
        vertical: AppDimensions.gutterSm,
      ),
      leading: Icon(icon, color: AppColors.royalCobalt, size: 24),
      title: Text(title, style: AppTextStyles.titleSm),
      subtitle: Text(subtitle, style: AppTextStyles.bodySm),
      trailing: trailing,
      onTap: onTap,
    );
  }
}
