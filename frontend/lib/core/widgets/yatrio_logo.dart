import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../constants/app_assets.dart';
import '../constants/app_colors.dart';

/// Renders the official Yatrio vector logo (SVG primary, PNG fallback).
class YatrioLogo extends StatelessWidget {
  const YatrioLogo({
    super.key,
    this.size = 96,
    this.withCircleBackdrop = false,
  });

  final double size;
  final bool withCircleBackdrop;

  @override
  Widget build(BuildContext context) {
    final logoSize = withCircleBackdrop ? size * 0.72 : size;

    final vector = SvgPicture.asset(
      AppAssets.yatrioLogoSvg,
      width: logoSize,
      height: logoSize,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => Image.asset(
        AppAssets.yatrioLogoPng,
        width: logoSize,
        height: logoSize,
        fit: BoxFit.contain,
      ),
    );

    if (!withCircleBackdrop) return vector;

    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: AppColors.iceBlue,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: vector,
    );
  }
}
