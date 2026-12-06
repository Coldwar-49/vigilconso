// OFFL-02 — déclencheurs de sync au lancement et au retour au premier plan (D-09).
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/providers/sync_provider.dart';

class SyncTriggerHost extends ConsumerStatefulWidget {
  const SyncTriggerHost({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<SyncTriggerHost> createState() => _SyncTriggerHostState();
}

class _SyncTriggerHostState extends ConsumerState<SyncTriggerHost> {
  late final AppLifecycleListener _listener;

  @override
  void initState() {
    super.initState();
    // Démarre l'abonnement à la connectivité dès le lancement.
    ref.read(syncControllerProvider);
    _listener = AppLifecycleListener(
      onResume: () => ref.read(syncControllerProvider.notifier).onResume(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Fire and forget : jamais attendu dans main.
      ref.read(syncControllerProvider.notifier).sync();
    });
  }

  @override
  void dispose() {
    _listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
