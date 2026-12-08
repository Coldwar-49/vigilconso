import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../design/design.dart';
import '../services/image_store_provider.dart';
import 'local_image_web.dart' if (dart.library.io) 'local_image_io.dart';

/// Image de rappel : fichier epingle localement si present, sinon telechargee
/// au premier affichage puis conservee (sur web : reseau direct).
class OfflineImage extends ConsumerStatefulWidget {
  const OfflineImage(
    this.url, {
    super.key,
    this.fit = BoxFit.cover,
    this.errorBuilder,
    this.width,
    this.height,
    this.semanticLabel,
  });

  final String url;
  final BoxFit fit;
  final Widget Function(BuildContext)? errorBuilder;
  final double? width;
  final double? height;

  /// Libellé de l'image réelle ; le repli garde le sien.
  final String? semanticLabel;

  @override
  ConsumerState<OfflineImage> createState() => _OfflineImageState();
}

class _OfflineImageState extends ConsumerState<OfflineImage> {
  String? _path;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) _resolve();
  }

  Future<void> _resolve() async {
    String? path;
    try {
      final store = ref.read(imageStoreProvider);
      path = await store.localPath(widget.url);
      if (!mounted) return;
      path ??= await store.download(widget.url);
    } catch (_) {
      path = null;
    }
    if (!mounted) return;
    setState(() {
      _path = path;
      _done = true;
    });
  }

  @override
  void didUpdateWidget(OfflineImage old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url && !kIsWeb) {
      _path = null;
      _done = false;
      _resolve();
    }
  }

  Widget _placeholder(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: widget.width,
      height: widget.height,
      color: cs.surfaceContainerHighest,
      child: Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.image_not_supported_outlined,
              size: 22, color: cs.onSurfaceVariant),
          const SizedBox(height: AppSpacing.xxs),
          Text('Image indisponible',
              style: Theme.of(context)
                  .textTheme
                  .labelSmall
                  ?.copyWith(color: cs.onSurfaceVariant)),
        ]),
      ),
    );
  }

  Widget _loading(BuildContext context) {
    return Container(
      width: widget.width,
      height: widget.height,
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }

  Widget _error(BuildContext context) =>
      widget.errorBuilder != null
          ? widget.errorBuilder!(context)
          : _placeholder(context);

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return buildLocalImage(
        url: widget.url,
        fit: widget.fit,
        width: widget.width,
        height: widget.height,
        semanticLabel: widget.semanticLabel,
        loadingBuilder: (c, child, p) => p == null ? child : _loading(c),
        errorBuilder: (c, e, s) => _error(c),
      );
    }
    if (!_done) return _loading(context);
    if (_path == null) return _error(context);
    return buildLocalImage(
      url: widget.url,
      path: _path,
      fit: widget.fit,
      width: widget.width,
      height: widget.height,
      semanticLabel: widget.semanticLabel,
      errorBuilder: (c, e, s) => _error(c),
    );
  }
}
