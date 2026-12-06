/// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint

import 'package:flutter/widgets.dart';

class $AssetsComponentsGen {
  const $AssetsComponentsGen();

  AssetGenImage get upgradeBg => const AssetGenImage('assets/components/upgrade_bg.png');
  AssetGenImage get upgradeClose => const AssetGenImage('assets/components/upgrade_close.png');

  List<AssetGenImage> get values => [upgradeBg, upgradeClose];
}

class $AssetsImagesGen {
  const $AssetsImagesGen();

  AssetGenImage get offline => const AssetGenImage('assets/images/offline.png');
  AssetGenImage get splash => const AssetGenImage('assets/images/splash.webp');

  List<AssetGenImage> get values => [offline, splash];
}

class Assets {
  Assets._();

  static const $AssetsComponentsGen components = $AssetsComponentsGen();
  static const $AssetsImagesGen images = $AssetsImagesGen();
}

class AssetGenImage {
  const AssetGenImage(this._assetName, {this.size, this.flavors = const {}});

  final String _assetName;
  final Size? size;
  final Set<String> flavors;

  Image image({
    Key? key,
    AssetBundle? bundle,
    ImageFrameBuilder? frameBuilder,
    ImageErrorWidgetBuilder? errorBuilder,
    String? semanticLabel,
    bool excludeFromSemantics = false,
    double? scale,
    double? width,
    double? height,
    Color? color,
    Animation<double>? opacity,
    BlendMode? colorBlendMode,
    BoxFit? fit,
    AlignmentGeometry alignment = Alignment.center,
    ImageRepeat repeat = ImageRepeat.noRepeat,
    Rect? centerSlice,
    bool matchTextDirection = false,
    bool gaplessPlayback = true,
    bool isAntiAlias = false,
    String? package,
    FilterQuality filterQuality = FilterQuality.low,
    int? cacheWidth,
    int? cacheHeight,
  }) {
    return Image.asset(
      _assetName,
      key: key,
      bundle: bundle,
      frameBuilder: frameBuilder,
      errorBuilder: errorBuilder,
      semanticLabel: semanticLabel,
      excludeFromSemantics: excludeFromSemantics,
      scale: scale,
      width: width,
      height: height,
      color: color,
      opacity: opacity,
      colorBlendMode: colorBlendMode,
      fit: fit,
      alignment: alignment,
      repeat: repeat,
      centerSlice: centerSlice,
      matchTextDirection: matchTextDirection,
      gaplessPlayback: gaplessPlayback,
      isAntiAlias: isAntiAlias,
      package: package,
      filterQuality: filterQuality,
      cacheWidth: cacheWidth,
      cacheHeight: cacheHeight,
    );
  }

  ImageProvider provider({AssetBundle? bundle, String? package}) =>
      AssetImage(_assetName, bundle: bundle, package: package);

  String get path => _assetName;
  String get keyName => _assetName;
}
