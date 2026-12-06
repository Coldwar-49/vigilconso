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
}) {
  return Image.file(
    File(path!),
    fit: fit,
    width: width,
    height: height,
    errorBuilder: errorBuilder,
  );
}
