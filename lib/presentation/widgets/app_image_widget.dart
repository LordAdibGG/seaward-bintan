import 'dart:convert';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:seaward/core/theme/app_colors.dart';

/// Universal Image Widget supporting:
/// 1. Base64 Data URI ('data:image/...')
/// 2. Remote Network URL ('http://...', 'https://...')
/// 3. Local Asset ('assets/...')
class AppImageWidget extends StatelessWidget {
  final String imageSource;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final Widget? placeholder;
  final Widget? errorWidget;

  const AppImageWidget({
    super.key,
    required this.imageSource,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.placeholder,
    this.errorWidget,
  });

  @override
  Widget build(BuildContext context) {
    Widget imageContent;

    if (imageSource.startsWith('data:image')) {
      final base64Content =
          imageSource.contains(',') ? imageSource.split(',').last : imageSource;
      try {
        final bytes = base64Decode(base64Content);
        imageContent = Image.memory(
          bytes,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (context, error, stackTrace) => _buildErrorWidget(),
        );
      } catch (_) {
        imageContent = _buildErrorWidget();
      }
    } else if (imageSource.startsWith('http://') ||
        imageSource.startsWith('https://')) {
      imageContent = CachedNetworkImage(
        imageUrl: imageSource,
        width: width,
        height: height,
        fit: fit,
        memCacheWidth: 800,
        placeholder: (context, url) =>
            placeholder ??
            Container(
              color: AppColors.surfaceVariant,
              child: const Center(
                  child: CircularProgressIndicator(strokeWidth: 2)),
            ),
        errorWidget: (context, url, error) => _buildErrorWidget(),
      );
    } else {
      imageContent = Image.asset(
        imageSource,
        width: width,
        height: height,
        fit: fit,
        cacheWidth: 800,
        errorBuilder: (context, error, stackTrace) => _buildErrorWidget(),
      );
    }

    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: imageContent,
      );
    }

    return imageContent;
  }

  Widget _buildErrorWidget() {
    return errorWidget ??
        Container(
          width: width,
          height: height,
          color: AppColors.surfaceVariant,
          child: const Center(
            child: Icon(Icons.broken_image, size: 36, color: Colors.grey),
          ),
        );
  }
}
