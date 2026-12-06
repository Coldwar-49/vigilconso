import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:vigiconso/models/sync_status.dart';
import 'package:vigiconso/widgets/sync_status_bar.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr_FR');
  });

  final now = DateTime.utc(2026, 12, 4, 15, 0);
  final last = DateTime.utc(2026, 12, 4, 14, 30);

  Future<void> pump(WidgetTester t, SyncStatus s,
      {VoidCallback? onRetry, double width = 400}) async {
    t.view.physicalSize = Size(width, 800);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      home: Scaffold(body: Column(children: [SyncStatusBar(status: s, onRetry: onRetry, now: now)])),
    ));
  }

  testWidgets('offline + date : un seul bandeau', (t) async {
    await pump(t, SyncStatus(lastSuccessAt: last, offline: true));
    expect(find.textContaining('Hors ligne · données du '), findsOneWidget);
    expect(find.byIcon(Icons.cloud_off), findsOneWidget);
    expect(find.text('Réessayer'), findsNothing);
  });

  testWidgets('offline sans date', (t) async {
    await pump(t, const SyncStatus(offline: true));
    expect(find.text('Hors ligne'), findsOneWidget);
  });

  testWidgets('en ligne idle avec date', (t) async {
    await pump(t, SyncStatus(lastSuccessAt: last));
    expect(find.textContaining('Mis à jour il y a 30 min'), findsOneWidget);
    expect(find.byIcon(Icons.cloud_off), findsNothing);
  });

  testWidgets('en ligne idle sans date -> vide', (t) async {
    await pump(t, const SyncStatus());
    expect(t.getSize(find.byType(SyncStatusBar)).height, 0);
  });

  testWidgets('syncing', (t) async {
    await pump(t, SyncStatus(lastSuccessAt: last, phase: SyncPhase.syncing));
    expect(find.text('Synchronisation…'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(t.getSize(find.byType(SyncStatusBar)).height, lessThanOrEqualTo(32));
  });

  testWidgets('syncing gagne sur offline', (t) async {
    await pump(t, SyncStatus(lastSuccessAt: last, phase: SyncPhase.syncing, offline: true));
    expect(find.text('Synchronisation…'), findsOneWidget);
    expect(find.textContaining('Hors ligne'), findsNothing);
  });

  testWidgets('failed (en ligne) : message + Réessayer', (t) async {
    var n = 0;
    await pump(t, SyncStatus(lastSuccessAt: last, phase: SyncPhase.failed), onRetry: () => n++);
    expect(find.textContaining('Échec de la synchronisation'), findsOneWidget);
    await t.tap(find.text('Réessayer'));
    expect(n, 1);
  });

  testWidgets('failed + offline : bandeau offline unique avec Réessayer', (t) async {
    var n = 0;
    await pump(t, SyncStatus(lastSuccessAt: last, phase: SyncPhase.failed, offline: true), onRetry: () => n++);
    expect(find.textContaining('Hors ligne · données du '), findsOneWidget);
    expect(find.textContaining('Échec'), findsNothing);
    expect(find.text('Réessayer'), findsOneWidget);
    await t.tap(find.text('Réessayer'));
    expect(n, 1);
  });

  testWidgets('pas de débordement à 320 px', (t) async {
    await pump(t, SyncStatus(lastSuccessAt: last, phase: SyncPhase.failed, offline: true), width: 320);
    expect(t.takeException(), isNull);
    await pump(t, SyncStatus(lastSuccessAt: last, phase: SyncPhase.failed), width: 320);
    expect(t.takeException(), isNull);
  });
}
