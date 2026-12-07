// Ensemble des ids lus, recalculé à chaque markAsRead (D-08).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/services/read_status_service.dart';

final readIdsProvider = FutureProvider<Set<String>>((ref) {
  void onChange() => ref.invalidateSelf();
  ReadStatusService.revision.addListener(onChange);
  ref.onDispose(() => ReadStatusService.revision.removeListener(onChange));
  return ReadStatusService.getReadIds();
}, retry: (_, __) => null);
