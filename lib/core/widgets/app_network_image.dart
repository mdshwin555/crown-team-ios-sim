import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:iconsax/iconsax.dart';

import '../config/app_config.dart';
import '../theme/app_colors.dart';

/// Resolves the API's relative image paths ("images/subjects/x.png",
/// "/storage/...") against the public storage URL.
String? resolveImageUrl(String? raw) {
  final value = raw?.trim();
  if (value == null || value.isEmpty) return null;
  if (value.startsWith('http://') || value.startsWith('https://')) return value;

  var path = value.startsWith('/') ? value.substring(1) : value;
  if (path.startsWith('storage/')) path = path.substring('storage/'.length);
  return '${AppConfig.storageBaseUrl}/$path';
}

class AppNetworkImage extends StatelessWidget {
  const AppNetworkImage({
    super.key,
    required this.path,
    this.fit = BoxFit.cover,
    this.placeholderIcon = Iconsax.book,
    this.placeholderImage,
  });

  final String? path;
  final BoxFit fit;
  final IconData placeholderIcon;

  /// An asset shown while loading and when there is no image (instead of the icon).
  final String? placeholderImage;

  @override
  Widget build(BuildContext context) {
    final url = resolveImageUrl(path);
    final asset = placeholderImage;
    final Widget placeholder = asset != null
        ? Image.asset(asset, fit: BoxFit.cover, width: double.infinity, height: double.infinity)
        : ColoredBox(
            color: AppColors.primary.withValues(alpha: 0.10),
            child: Center(child: Icon(placeholderIcon, size: 40, color: AppColors.primary)),
          );

    if (url == null) return placeholder;

    return CachedNetworkImage(
      imageUrl: url,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      placeholder: (_, _) => asset != null ? placeholder : ColoredBox(color: AppColors.primary.withValues(alpha: 0.06)),
      errorWidget: (_, _, _) => placeholder,
    );
  }
}
