import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/services/widget_link_handler.dart';
import 'package:vigiconso/services/widget_service.dart';

/// Écoute le lien de lancement (démarrage à froid) et les clics du widget
/// (app ouverte) puis ouvre la fiche correspondante (D-08).
class WidgetLinkHost extends ConsumerStatefulWidget {
  const WidgetLinkHost({
    super.key,
    required this.child,
    this.enabled = true,
    this.initialLink,
    this.clicks,
    this.navigatorKey,
  });

  final Widget child;
  final bool enabled;
  final Future<Uri?> Function()? initialLink;
  final Stream<Uri?> Function()? clicks;
  final GlobalKey<NavigatorState>? navigatorKey;

  @override
  ConsumerState<WidgetLinkHost> createState() => _WidgetLinkHostState();
}

class _WidgetLinkHostState extends ConsumerState<WidgetLinkHost> {
  StreamSubscription<Uri?>? _sub;

  Future<void> _open(Uri? uri) async {
    if (!widget.enabled) return;
    await openWidgetLink(uri, ref.read(localRappelStoreProvider),
        key: widget.navigatorKey);
  }

  @override
  void initState() {
    super.initState();
    try {
      _sub = (widget.clicks ?? WidgetSync.clicks)()
          .listen((u) => unawaited(_open(u)), onError: (_) {});
    } catch (_) {}
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || !widget.enabled) return;
      try {
        final uri = await (widget.initialLink ?? WidgetSync.initialLink)();
        if (!mounted) return;
        await _open(uri);
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
