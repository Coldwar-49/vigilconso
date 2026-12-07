// Briques partagées de la phase 9 : StateMessage, ContentWidth, destructif.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/widgets/content_width.dart';
import 'package:vigiconso/widgets/pull_to_refresh.dart';
import 'package:vigiconso/widgets/state_message.dart';

import '../helpers/pump_themed.dart';

void main() {
  group('StateMessage', () {
    testWidgets('titre, texte et action appelée une fois', (tester) async {
      var taps = 0;
      await pumpThemed(
        tester,
        StateMessage(
          icon: Icons.inbox,
          title: 'Titre',
          message: 'Texte',
          actionLabel: 'Réessayer',
          onAction: () => taps++,
        ),
      );
      expect(find.text('Titre'), findsOneWidget);
      expect(find.text('Texte'), findsOneWidget);
      expect(find.byType(AppButton), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      expect(taps, 1);
    });

    testWidgets('sans actionLabel : aucun bouton', (tester) async {
      await pumpThemed(
          tester, const StateMessage(icon: Icons.inbox, title: 'Titre'));
      expect(find.byType(AppButton), findsNothing);
    });

    for (final isError in [false, true]) {
      testWidgets('couleurs du cercle (isError: $isError)', (tester) async {
        await pumpThemed(
            tester,
            StateMessage(
                icon: Icons.inbox, title: 'Titre', isError: isError));
        final cs = Theme.of(tester.element(find.text('Titre'))).colorScheme;
        final circle = tester.widget<Container>(find.ancestor(
            of: find.byIcon(Icons.inbox), matching: find.byType(Container)));
        expect((circle.decoration! as BoxDecoration).color,
            isError ? cs.errorContainer : cs.surfaceContainerHighest);
        expect(tester.widget<Icon>(find.byIcon(Icons.inbox)).color,
            isError ? cs.onErrorContainer : cs.onSurfaceVariant);
      });
    }

    testWidgets('tirer vers le bas actualise une seule fois', (tester) async {
      var calls = 0;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: PullToRefresh(
            onRefresh: () async => calls++,
            child: const StateMessage(icon: Icons.inbox, title: 'Titre'),
          ),
        ),
      ));
      await tester.drag(find.byType(StateMessage), const Offset(0, 300));
      await tester.pumpAndSettle();
      expect(calls, 1);
    });

    testWidgets('scrollable: false dans un ListView', (tester) async {
      await pumpThemed(
        tester,
        ListView(children: const [
          StateMessage(
              icon: Icons.inbox, title: 'Titre', scrollable: false),
        ]),
      );
      expect(find.text('Titre'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final brightness in Brightness.values) {
      testWidgets('320 px et texte 200 % ($brightness)', (tester) async {
        await pumpThemed(
          tester,
          StateMessage(
            icon: Icons.error_outline,
            title: 'Impossible de charger les rappels',
            message: 'Vérifiez votre connexion puis réessayez dans un instant.',
            actionLabel: 'Réessayer',
            actionIcon: Icons.refresh,
            onAction: () {},
            isError: true,
          ),
          brightness: brightness,
          textScale: 2.0,
          width: 320,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('ContentWidth', () {
    for (final (screen, expected) in [(1000.0, 640.0), (360.0, 360.0)]) {
      testWidgets('écran de $screen px : enfant de $expected', (tester) async {
        tester.view.physicalSize = Size(screen, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(const MaterialApp(
          home: ContentWidth(
            child: SizedBox(key: Key('child'), width: double.infinity),
          ),
        ));
        expect(tester.getSize(find.byKey(const Key('child'))).width, expected);
      });
    }
  });

  group('AppButtonVariant.destructive', () {
    for (final brightness in Brightness.values) {
      testWidgets('fond error, texte onError ($brightness)', (tester) async {
        await pumpThemed(
          tester,
          AppButton(
              label: 'Supprimer',
              variant: AppButtonVariant.destructive,
              onPressed: () {}),
          brightness: brightness,
        );
        await tester.pumpAndSettle();
        final cs =
            Theme.of(tester.element(find.text('Supprimer'))).colorScheme;
        final style =
            tester.widget<FilledButton>(find.byType(FilledButton)).style!;
        expect(style.backgroundColor!.resolve({}), cs.error);
        expect(style.foregroundColor!.resolve({}), cs.onError);
      });
    }

    testWidgets('loading désactive le bouton', (tester) async {
      await pumpThemed(
        tester,
        AppButton(
            label: 'Supprimer',
            variant: AppButtonVariant.destructive,
            loading: true,
            onPressed: () {}),
      );
      expect(
          tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNull);
    });
  });
}
