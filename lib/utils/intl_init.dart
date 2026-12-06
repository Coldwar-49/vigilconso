import 'package:intl/date_symbol_data_local.dart';

bool _frReady = false;

/// Charge les données de locale fr_FR (idempotent). Nécessaire dans tout
/// isolate où main() ne s'exécute pas (Workmanager) — CR-01.
/// intl charge les données de façon synchrone : l'appel non attendu suffit
/// en code synchrone ; en code async, l'attendre.
Future<void> ensureFrDateFormatting() {
  if (_frReady) return Future<void>.value();
  _frReady = true;
  return initializeDateFormatting('fr_FR');
}
