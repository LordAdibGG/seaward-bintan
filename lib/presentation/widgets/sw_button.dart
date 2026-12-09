import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seaward/core/theme/app_colors.dart';
import 'package:seaward/core/theme/app_text_styles.dart';
import 'package:seaward/core/theme/app_spacing.dart';

/// Custom Button Variants for SeaWard
/// Variants: primary, outline, text, danger, loading state
class SwButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final SwButtonVariant variant;
  final IconData? icon;
  final bool isLoading;
  final double? width;
  final double height;

  const SwButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = SwButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.width,
    this.height = AppSpacing.buttonHeight,
  });

  const SwButton.outline({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.width,
    this.height = AppSpacing.buttonHeight,
  }) : variant = SwButtonVariant.outline;

  const SwButton.text({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.width,
    this.height = 44,
  }) : variant = SwButtonVariant.text;

  const SwButton.danger({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.width,
    this.height = AppSpacing.buttonHeight,
  }) : variant = SwButtonVariant.danger;

  @override
  Widget build(BuildContext context) {
    final child = _buildChild();

    return SizedBox(
      width: width ?? double.infinity,
      height: height,
      child: switch (variant) {
        SwButtonVariant.primary => _PrimaryButton(
            onPressed: isLoading ? null : onPressed,
            child: child,
          ),
        SwButtonVariant.outline => _OutlineButton(
            onPressed: isLoading ? null : onPressed,
            child: child,
          ),
        SwButtonVariant.text => _TextButton(
            onPressed: isLoading ? null : onPressed,
            child: child,
          ),
        SwButtonVariant.danger => _DangerButton(
            onPressed: isLoading ? null : onPressed,
            child: child,
          ),
      },
    );
  }

  Widget _buildChild() {
    if (isLoading) {
      return const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          color: Colors.white,
        ),
      );
    }
    if (icon != null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 8),
          Text(label, style: AppTextStyles.buttonText),
        ],
      );
    }
    return Text(label, style: AppTextStyles.buttonText);
  }
}

enum SwButtonVariant { primary, outline, text, danger }

class _PrimaryButton extends StatelessWidget {
  final Widget child;
  final VoidCallback? onPressed;
  const _PrimaryButton({required this.child, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: onPressed == null
            ? null
            : const LinearGradient(
                colors: [AppColors.primaryDark, AppColors.primary, AppColors.primaryLight],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
        color: onPressed == null ? Colors.grey[300] : null,
        borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
        boxShadow: onPressed == null
            ? []
            : [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
        child: InkWell(
          onTap: onPressed == null
              ? null
              : () {
                  HapticFeedback.lightImpact();
                  onPressed!();
                },
          borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
          child: Center(
            child: DefaultTextStyle(
              style: AppTextStyles.buttonText.copyWith(
                color: onPressed == null ? Colors.grey[500] : Colors.white,
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _OutlineButton extends StatelessWidget {
  final Widget child;
  final VoidCallback? onPressed;
  const _OutlineButton({required this.child, this.onPressed});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
        border: Border.all(
          color: onPressed == null ? Colors.grey[300]! : color,
          width: 1.5,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
        child: InkWell(
          onTap: onPressed == null
              ? null
              : () {
                  HapticFeedback.lightImpact();
                  onPressed!();
                },
          borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
          child: Center(
            child: DefaultTextStyle(
              style: AppTextStyles.buttonText.copyWith(
                color: onPressed == null ? Colors.grey[400] : color,
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _TextButton extends StatelessWidget {
  final Widget child;
  final VoidCallback? onPressed;
  const _TextButton({required this.child, this.onPressed});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
        child: Center(
          child: DefaultTextStyle(
            style: AppTextStyles.buttonText.copyWith(color: color),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _DangerButton extends StatelessWidget {
  final Widget child;
  final VoidCallback? onPressed;
  const _DangerButton({required this.child, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.error,
        borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
        boxShadow: onPressed == null
            ? []
            : [
                BoxShadow(
                  color: AppColors.error.withValues(alpha: 0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
        child: InkWell(
          onTap: onPressed == null
              ? null
              : () {
                  HapticFeedback.mediumImpact();
                  onPressed!();
                },
          borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
          child: Center(
            child: DefaultTextStyle(
              style: AppTextStyles.buttonText.copyWith(color: Colors.white),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
