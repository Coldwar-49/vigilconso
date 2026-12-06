import 'package:flutter/widgets.dart';

import '../utils/image_utils.dart';

Widget buildLocalImage({
  required String url,
  String? path,
  BoxFit fit = BoxFit.cover,
  double? width,
  double? height,
  ImageErrorWidgetBuilder? errorBuilder,
  ImageLoadingBuilder? loadingBuilder,
}) {
  return Image.network(
    ImageUtils.proxiedUrl(url),
    fit: fit,
    width: width,
    height: height,
    loadingBuilder: loadingBuilder,
    errorBuilder: errorBuilder,
  );
}
