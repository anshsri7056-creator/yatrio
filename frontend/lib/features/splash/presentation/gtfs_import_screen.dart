import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/routing/route_names.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/yatrio_logo.dart';
import '../../../state/app_state.dart';
import '../../offline_transit/services/gtfs_importer_service.dart';

/// Clean first-time offline setup screen shown only if local transit data
/// needs initialization or recovery. Never exposes raw SQL or GTFS internals.
class GtfsImportScreen extends StatefulWidget {
  const GtfsImportScreen({super.key, this.importer});

  final GtfsImporterService? importer;

  @override
  State<GtfsImportScreen> createState() => _GtfsImportScreenState();
}

class _GtfsImportScreenState extends State<GtfsImportScreen> {
  double _progress = 0.0;
  bool _isSettingUp = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _runSetup();
  }

  Future<void> _runSetup() async {
    setState(() {
      _error = null;
      _isSettingUp = true;
      _progress = 0.05;
    });

    try {
      final svc = widget.importer ?? GtfsImporterService();
      await svc.importBundledIfNeeded(
        onProgress: (p) {
          if (!mounted) return;
          setState(() {
            _progress = p.fraction;
          });
        },
      );
      if (!mounted) return;
      final done = context.read<AppState>().onboardingCompleted;
      context.go(done ? RoutePaths.home : RoutePaths.onboarding);
    } catch (e, st) {
      debugPrint('Offline transit setup failed: $e\n$st');
      if (!mounted) return;
      setState(() {
        _isSettingUp = false;
        _error = 'Unable to prepare offline transit data right now. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.deepNavy,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.gutterLg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: YatrioLogo(size: 72, withCircleBackdrop: true)),
              const SizedBox(height: AppDimensions.gutterLg),
              Text(
                'Yatrio',
                textAlign: TextAlign.center,
                style: AppTextStyles.headlineMd.copyWith(color: AppColors.white),
              ),
              const SizedBox(height: AppDimensions.gutterSm),
              Text(
                'Preparing offline maps and transit data',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMd.copyWith(color: AppColors.mistSurface),
              ),
              const SizedBox(height: AppDimensions.gutterLg),
              if (_isSettingUp)
                LinearProgressIndicator(
                  value: _progress > 0.05 ? _progress.clamp(0.0, 1.0) : null,
                  backgroundColor: AppColors.white.withValues(alpha: 0.2),
                  color: AppColors.teal,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(8),
                ),
              if (_error != null) ...[
                const SizedBox(height: AppDimensions.gutterMd),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySm.copyWith(color: Colors.amberAccent),
                ),
                const SizedBox(height: AppDimensions.gutterMd),
                Center(
                  child: FilledButton.icon(
                    onPressed: _runSetup,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
