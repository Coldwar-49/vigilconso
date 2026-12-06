// D-16 — formatage de la date de dernière synchronisation.
import 'package:intl/intl.dart';

import 'intl_init.dart';

class SyncDateFormat {
  SyncDateFormat._();

  static String format(DateTime lastSuccessUtc, {DateTime? now}) {
    final ref = now ?? DateTime.now();
    final diff = ref.difference(lastSuccessUtc);
    if (diff.inMinutes < 1) return "à l'instant";
    if (diff.inMinutes < 60) return 'il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'il y a ${diff.inHours} h';
    return 'le ${absolute(lastSuccessUtc)}';
  }

  static String absolute(DateTime lastSuccessUtc) {
    ensureFrDateFormatting(); // CR-01 : isolate de fond
    final local = lastSuccessUtc.toLocal();
    final day = DateFormat('d MMM', 'fr_FR').format(local);
    final time = DateFormat('HH:mm').format(local);
    return '$day à $time';
  }
}
