import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shimmer/shimmer.dart';

import '../../core/platform/platform_adapter.dart';
import '../feedback/widget_theme.dart';

Widget _errorBuilder(BuildContext context, String url, Object error, {double? width, double? height}) =>
    SizedBox(width: width, height: height, child: const Center(child: Icon(Icons.error)));

Widget _cachePlaceholder(BuildContext context, String url, {double? width, double? height}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final base = isDark ? Colors.grey.shade800 : Colors.grey.shade200;
  return Shimmer.fromColors(
    baseColor: base,
    highlightColor: isDark ? Colors.grey.shade700 : Colors.grey.shade100,
    child: Container(width: width, height: height, color: base),
  );
}

class CachedConfig {
  final Widget Function(BuildContext context, String url, Object error, {double? width, double? height}) errorBuilder;
  final Widget Function(BuildContext context, String url, {double? width, double? height}) placeholder;

  const CachedConfig({this.errorBuilder = _errorBuilder, this.placeholder = _cachePlaceholder});
}

class CachedImage extends StatelessWidget {
  final String? imageUrl, assetUrl, filePath, package;
  final Uint8List? memory;
  final double? width, height;
  final BorderRadiusGeometry? borderRadius;
  final BoxFit? fit;
  final Color? imageColor;
  final CachedConfig? config;
  final FilterQuality filterQuality;

  const CachedImage({
    super.key,
    this.imageUrl,
    this.assetUrl,
    this.filePath,
    this.memory,
    this.width,
    this.height,
    this.borderRadius,
    this.fit,
    this.imageColor,
    this.config,
    this.package,
    this.filterQuality = FilterQuality.low,
  });

  int? _px(double? v, double dpr) => (v != null && v.isFinite && v > 0) ? (v * dpr).round() : null;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final memW = _px(width, dpr), memH = _px(height, dpr);
    final cfg = config ?? const CachedConfig();

    final fileProvider = localFileImageProvider(filePath);
    final localProvider = switch ((fileProvider, assetUrl, memory)) {
      (final f?, _, _) => f,
      (_, final a?, _) when a.isNotEmpty => AssetImage(a, package: package) as ImageProvider,
      (_, _, final m?) => MemoryImage(m),
      _ => null,
    };

    final Widget child;
    if (localProvider != null) {
      child = Image(
        image: ResizeImage.resizeIfNeeded(memW, memH, localProvider),
        width: width,
        height: height,
        fit: fit,
        color: imageColor,
        filterQuality: filterQuality,
        gaplessPlayback: true,
      );
    } else if (imageUrl != null && imageUrl!.isNotEmpty) {
      if (imageUrl!.startsWith('blob:') || imageUrl!.startsWith('data:')) {
        child = Image.network(
          imageUrl!,
          width: width,
          height: height,
          fit: fit,
          color: imageColor,
          filterQuality: filterQuality,
          errorBuilder: (ctx, err, _) => cfg.errorBuilder(ctx, imageUrl!, err, width: width, height: height),
        );
      } else {
        child = CachedNetworkImage(
          imageUrl: imageUrl!,
          width: width,
          height: height,
          fit: fit,
          color: imageColor,
          filterQuality: filterQuality,
          fadeInDuration: Duration.zero,
          fadeOutDuration: Duration.zero,
          placeholderFadeInDuration: Duration.zero,
          useOldImageOnUrlChange: true,
          memCacheWidth: memW,
          memCacheHeight: memH,
          placeholder: (ctx, url) => cfg.placeholder(ctx, url, width: width, height: height),
          errorWidget: (ctx, url, err) => cfg.errorBuilder(ctx, url, err, width: width, height: height),
        );
      }
    } else {
      child = cfg.placeholder(context, '', width: width, height: height);
    }

    return ClipRRect(borderRadius: borderRadius ?? BorderRadius.circular(widgetTheme.radius), child: child);
  }
}
