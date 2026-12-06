// OFFL-03 — bandeau d'état de sync piloté par syncControllerProvider.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/providers/sync_provider.dart';
import 'package:vigiconso/widgets/sync_status_bar.dart';

class SyncStatusBanner extends ConsumerWidget {
  const SyncStatusBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SyncStatusBar(
      status: ref.watch(syncControllerProvider),
      onRetry: () =>
          ref.read(syncControllerProvider.notifier).sync(force: true),
    );
  }
}
