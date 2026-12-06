import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:vigiconso/models/sync_status.dart';
import 'package:vigiconso/utils/sync_date_format.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr_FR');
  });

  final now = DateTime.utc(2026, 12, 5, 12, 0);

  group('SyncDateFormat.format', () {
    test('moins d\'une minute', () {
      expect(SyncDateFormat.format(now.subtract(const Duration(seconds: 30)), now: now), "à l'instant");
      expect(SyncDateFormat.format(now.subtract(const Duration(seconds: 59)), now: now), "à l'instant");
    });
    test('minutes', () {
      expect(SyncDateFormat.format(now.subtract(const Duration(minutes: 1)), now: now), 'il y a 1 min');
      expect(SyncDateFormat.format(now.subtract(const Duration(minutes: 59)), now: now), 'il y a 59 min');
    });
    test('heures', () {
      expect(SyncDateFormat.format(now.subtract(const Duration(minutes: 60)), now: now), 'il y a 1 h');
      expect(SyncDateFormat.format(now.subtract(const Duration(hours: 23, minutes: 59)), now: now), 'il y a 23 h');
    });
    test('absolu au-delà de 24 h', () {
      final d = now.subtract(const Duration(hours: 24));
      final l = d.toLocal();
      final expected = 'le ${DateFormat('d MMM', 'fr_FR').format(l)} à ${DateFormat('HH:mm').format(l)}';
      expect(SyncDateFormat.format(d, now: now), expected);
    });
    test('date locale fixe', () {
      final d = DateTime(2026, 12, 2, 14, 30);
      expect(SyncDateFormat.format(d, now: DateTime(2026, 12, 5, 12)), 'le 2 déc. à 14:30');
    });
    test('futur -> à l\'instant', () {
      expect(SyncDateFormat.format(now.add(const Duration(minutes: 5)), now: now), "à l'instant");
    });
  });

  test('absolute', () {
    expect(SyncDateFormat.absolute(DateTime(2026, 12, 4, 14, 30)), '4 déc. à 14:30');
  });

  group('SyncStatus.needsFirstSync', () {
    test('vrai : vide, jamais synchronisé, sans connectivité', () {
      expect(const SyncStatus(localEmpty: true, noConnectivity: true, offline: true).needsFirstSync, isTrue);
    });
    test('faux : appareil connecté dont la sync a échoué', () {
      expect(
        const SyncStatus(localEmpty: true, offline: true, phase: SyncPhase.failed).needsFirstSync,
        isFalse,
      );
    });
    test('faux : lastSuccessAt présent ou base non vide', () {
      expect(SyncStatus(localEmpty: true, noConnectivity: true, lastSuccessAt: now).needsFirstSync, isFalse);
      expect(const SyncStatus(localEmpty: false, noConnectivity: true).needsFirstSync, isFalse);
    });
    test('copyWith conserve noConnectivity', () {
      final s = const SyncStatus(noConnectivity: true).copyWith(phase: SyncPhase.syncing);
      expect(s.noConnectivity, isTrue);
      expect(s.copyWith(noConnectivity: false).noConnectivity, isFalse);
    });
    test('copyWith clearError', () {
      final s = const SyncStatus(errorMessage: 'x').copyWith(clearError: true);
      expect(s.errorMessage, isNull);
    });
  });
}
