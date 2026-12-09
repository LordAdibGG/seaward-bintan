import 'package:flutter/material.dart';
import 'package:seaward/core/theme/app_colors.dart';
import 'package:seaward/core/theme/app_text_styles.dart';

class ReportStatusBadge extends StatelessWidget {
  final String status;

  const ReportStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    String label;
    Color color;

    switch (status.toLowerCase()) {
      case 'draf':
        label = 'Draf (Offline)';
        color = AppColors.statusDraft;
        break;
      case 'menunggu':
        label = 'Menunggu Verifikasi';
        color = AppColors.statusPending;
        break;
      case 'terverifikasi':
        label = 'Terverifikasi';
        color = AppColors.statusVerified;
        break;
      case 'ditolak':
        label = 'Ditolak';
        color = AppColors.statusRejected;
        break;
      case 'kedaluwarsa':
        label = 'Kedaluwarsa (>30 Hari)';
        color = AppColors.statusExpired;
        break;
      default:
        label = status;
        color = AppColors.statusDraft;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color, width: 1),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class IucnBadge extends StatelessWidget {
  final String status;

  const IucnBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final color = AppColors.getIucnColor(status);
    final isDarkBg = ThemeData.estimateBrightnessForColor(color) == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: color == Colors.white ? const Color(0xFFCBD5E1) : Colors.transparent,
          width: 1,
        ),
      ),
      child: Text(
        status,
        style: AppTextStyles.labelSmall.copyWith(
          color: isDarkBg ? Colors.white : const Color(0xFF1E293B),
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }
}

class ProtectionBadge extends StatelessWidget {
  final String status;

  const ProtectionBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final isProtected = status == 'dilindungi';
    final color = isProtected ? AppColors.teal : Colors.grey;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isProtected ? Icons.shield : Icons.shield_outlined,
            size: 14,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            isProtected ? 'Dilindungi' : 'Tidak Dilindungi',
            style: AppTextStyles.labelSmall.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
