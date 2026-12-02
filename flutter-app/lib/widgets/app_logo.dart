import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';

class AppLogo extends StatelessWidget {
  final double height;
  final bool showTagline;
  final bool isHorizontal;
  final Color? textColor;

  const AppLogo({
    super.key,
    this.height = 42,
    this.showTagline = false,
    this.isHorizontal = false,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    if (isHorizontal) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Image.asset(
            AppConstants.logoAssetPath,
            height: height,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => _fallbackLogo(),
          ),
          if (showTagline) ...[
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  AppConstants.appName,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: height * 0.45,
                    color: textColor ?? AppColors.primaryDark,
                    letterSpacing: -0.5,
                  ),
                ),
                Text(
                  AppConstants.appTagline,
                  style: TextStyle(
                    fontSize: height * 0.22,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Image.asset(
          AppConstants.logoAssetPath,
          height: height,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => _fallbackLogo(),
        ),
        if (showTagline) ...[
          const SizedBox(height: 4),
          Text(
            AppConstants.appTagline,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: textColor ?? AppColors.textSecondary,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ],
    );
  }

  Widget _fallbackLogo() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.shopping_bag_rounded, color: Colors.white, size: 20),
        ),
        const SizedBox(width: 8),
        Text(
          AppConstants.appName,
          style: TextStyle(
            fontSize: height * 0.5,
            fontWeight: FontWeight.w900,
            color: AppColors.primary,
            letterSpacing: -0.5,
          ),
        ),
      ],
    );
  }
}
