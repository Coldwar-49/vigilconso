// Lecteur d'écran, cibles tactiles et annonces (10-03, POLISH-03).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/services/image_store.dart';
import 'package:vigiconso/widgets/home/latest_alert_card.dart';
import 'package:vigiconso/widgets/rappel_card.dart';

import 'helpers/offline_overrides.dart';
import 'helpers/pump_themed.dart';

final _now = DateTime(2026, 12, 7);

const Map<String, dynamic> _yaourt = {
  'libelle': 'Yaourt nature',
  'marque_produit': 'Danone',
  'categorie_produit': 'alimentation',
  'risques_encourus': 'Listeria',
  'date_publication': '2026-12-05',
};

const _withImage = {
  ..._yaourt,
  'liens_vers_les_images': 'https://example.test/photo.jpg',
};

/// Chaque image a un fichier « local » : l'image réelle est construite.
class _LocalImageStore extends ImageStore {
  @override
  Future<String?> localPath(String url) async => 'absent.jpg';
}

/// Ni fichier local ni téléchargement : le repli est affiché.
class _MissingImageStore extends ImageStore {
  @override
  Future<String?> localPath(String url) async => null;

  @override
  Future<String?> download(String url) async => null;
}

Future<void> _pump(WidgetTester t, Widget child, {ImageStore? images}) async {
  await pumpThemed(
    t,
    ProviderScope(
      overrides: offlineTestOverrides(imageStore: images),
      child: SingleChildScrollView(child: child),
    ),
  );
}

RappelCard _card(Map<String, dynamic> rappel,
        {bool isRead = false, Widget? trailing, VoidCallback? onTap}) =>
    RappelCard(
      rappel: rappel,
      isRead: isRead,
      trailing: trailing,
      onTap: onTap ?? () {},
      now: _now,
    );

void main() {
  group('cartes', () {
    testWidgets('libellé unique, dans l\'ordre, avec le danger', (t) async {
      final handle = t.ensureSemantics();
      await _pump(t, _card(_yaourt));

      final title = find.bySemanticsLabel(RegExp('Yaourt nature'));
      expect(title, findsOneWidget);
      final label = t.getSemantics(title).label;
      expect(
          label,
          startsWith('Yaourt nature, Danone, 05/12/2026, Alimentation, '
              'danger : Listeria, nouveau, non lu'));
      for (final part in ['Yaourt nature', 'Danone', 'Listeria']) {
        expect(part.allMatches(label).length, 1, reason: label);
      }
      // Les textes visibles ne sont pas relus à part.
      expect(find.bySemanticsLabel('Danger : Listeria'), findsNothing);
      expect(find.bySemanticsLabel('Non lu'), findsNothing);
      expect(t.getSemantics(title),
          isSemantics(isButton: true, hasTapAction: true));
      handle.dispose();
    });

    testWidgets('parties vides omises', (t) async {
      final handle = t.ensureSemantics();
      await _pump(t, _card({'libelle': 'Jouet'}, isRead: true));

      final label =
          t.getSemantics(find.bySemanticsLabel(RegExp('Jouet'))).label;
      expect(label, 'Jouet\nImage indisponible');
      handle.dispose();
    });

    testWidgets('le cœur des favoris reste un nœud distinct', (t) async {
      final handle = t.ensureSemantics();
      var removed = 0;
      var opened = 0;
      await _pump(
        t,
        _card(
          _yaourt,
          onTap: () => opened++,
          trailing: IconButton(
            icon: const Icon(Icons.favorite),
            tooltip: 'Retirer des favoris',
            onPressed: () => removed++,
          ),
        ),
      );

      final card =
          t.getSemantics(find.bySemanticsLabel(RegExp('Yaourt nature')));
      final heart = t.getSemantics(find.byType(IconButton));
      expect(heart.id, isNot(card.id));
      expect(heart,
          isSemantics(tooltip: 'Retirer des favoris', hasTapAction: true));
      expect(card.tooltip, isEmpty);

      t.semantics.tap(find.semantics.byPredicate((n) => n.id == heart.id));
      await t.pump();
      expect((removed, opened), (1, 0));
      handle.dispose();
    });

    testWidgets('vignette réelle : « Photo du produit »', (t) async {
      final handle = t.ensureSemantics();
      await _pump(t, _card(_withImage), images: _LocalImageStore());

      final label = t
          .getSemantics(find.bySemanticsLabel(RegExp('Yaourt nature')))
          .label;
      expect('Photo du produit'.allMatches(label).length, 1, reason: label);
      expect(label, isNot(contains('Image indisponible')));
      handle.dispose();
    });

    testWidgets('repli : « Image indisponible » seul', (t) async {
      final handle = t.ensureSemantics();
      await _pump(t, _card(_withImage), images: _MissingImageStore());
      await t.pump();

      final label = t
          .getSemantics(find.bySemanticsLabel(RegExp('Yaourt nature')))
          .label;
      expect(label, contains('Image indisponible'));
      expect(label, isNot(contains('Photo du produit')));
      handle.dispose();
    });

    testWidgets('dernière alerte : titre, marque, date, nouveau', (t) async {
      final handle = t.ensureSemantics();
      await _pump(
          t, LatestAlertCard(rappel: _yaourt, onTap: () {}, now: _now));

      final title = find.bySemanticsLabel(RegExp('Yaourt nature'));
      expect(title, findsOneWidget);
      expect(t.getSemantics(title).label,
          'Yaourt nature, Danone, 05/12/2026, nouveau\nImage indisponible');
      expect(t.getSemantics(title),
          isSemantics(isButton: true, hasTapAction: true));
      handle.dispose();
    });

    testWidgets('badges lus « Non lu » et « Nouveau », capitales à l\'écran',
        (t) async {
      final handle = t.ensureSemantics();
      await _pump(
        t,
        const Column(children: [
          AppBadge(label: 'NON LU', semanticsLabel: 'Non lu'),
          AppBadge(label: 'NOUVEAU', semanticsLabel: 'Nouveau'),
        ]),
      );

      expect(find.text('NON LU'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Non lu')), findsWidgets);
      expect(find.bySemanticsLabel(RegExp('NON LU')), findsNothing);
      expect(find.bySemanticsLabel(RegExp('NOUVEAU')), findsNothing);
      handle.dispose();
    });
  });
}
