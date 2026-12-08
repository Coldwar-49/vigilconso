import 'dart:io';

import 'package:flutter/widgets.dart';

Widget buildLocalImage({
  required String url,
  String? path,
  BoxFit fit = BoxFit.cover,
  double? width,
  double? height,
  ImageErrorWidgetBuilder? errorBuilder,
  ImageLoadingBuilder? loadingBuilder,
  String? semanticLabel,
}) {
  return Image.file(
    File(path!),
    fit: fit,
    width: width,
    height: height,
    errorBuilder: errorBuilder,
    // `frameBuilder` est sauté en cas d'erreur : le repli n'est pas doublé.
    frameBuilder: semanticLabel == null
        ? null
        : (context, child, frame, sync) =>
            Semantics(image: true, label: semanticLabel, child: child),
  );
}
