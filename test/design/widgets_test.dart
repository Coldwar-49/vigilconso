import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigiconso/design/design.dart';

import '../helpers/pump_themed.dart';

const _brightnesses = [Brightness.light, Brightness.dark];
const _scales = [1.0, 1.3];

void main() {
  for (final b in _brightnesses) {
    for (final s in _scales) {
      group('Composants ($b, texte x$s)', () {
        group('AppCard', () {
          testWidgets('affiche le contenu et réagit au tap', (tester) async {
            var taps = 0;
            await pumpThemed(
              tester,
              AppCard(onTap: () => taps++, child: const Text('Contenu')),
              brightness: b,
              textScale: s,
            );
            expect(find.text('Contenu'), findsOneWidget);
            await tester.tap(find.text('Contenu'));
            expect(taps, 1);
            expect(tester.takeException(), isNull);
          });

          testWidgets('hérite de la forme du thème (rayon 20)', (tester) async {
            await pumpThemed(tester, const AppCard(child: Text('x')),
                brightness: b, textScale: s);
            expect(tester.widget<Card>(find.byType(Card)).shape, isNull);
            final ctx = tester.element(find.byType(Card));
            final shape = Theme.of(ctx).cardTheme.shape as RoundedRectangleBorder;
            expect(shape.borderRadius,
                BorderRadius.circular(AppRadius.lg));
            expect(AppRadius.lg, 20);
          });

          testWidgets('semanticLabel exposé', (tester) async {
            final handle = tester.ensureSemantics();
            await pumpThemed(
              tester,
              const AppCard(semanticLabel: 'Carte test', child: Text('x')),
              brightness: b,
              textScale: s,
            );
            expect(find.bySemanticsLabel(RegExp('Carte test')), findsOneWidget);
            handle.dispose();
          });
        });

        group('AppBadge', () {
          testWidgets('affiche le libellé, taille >= 11', (tester) async {
            await pumpThemed(tester, const AppBadge(label: 'NON LU'),
                brightness: b, textScale: s);
            expect(find.text('NON LU'), findsOneWidget);
            final style = tester.widget<Text>(find.text('NON LU')).style;
            expect(style!.fontSize, greaterThanOrEqualTo(11));
            expect(tester.takeException(), isNull);
          });
        });

        group('AppButton', () {
          testWidgets('primaire : FilledButton et tap', (tester) async {
            var taps = 0;
            await pumpThemed(
                tester, AppButton(label: 'Valider', onPressed: () => taps++),
                brightness: b, textScale: s);
            expect(find.byType(FilledButton), findsOneWidget);
            await tester.tap(find.byType(FilledButton));
            expect(taps, 1);
            expect(tester.takeException(), isNull);
          });

          testWidgets('onPressed null transmis tel quel', (tester) async {
            await pumpThemed(
                tester, const AppButton(label: 'X', onPressed: null),
                brightness: b, textScale: s);
            expect(
                tester
                    .widget<FilledButton>(find.byType(FilledButton))
                    .onPressed,
                isNull);
          });

          testWidgets('variantes secondaire et tertiaire', (tester) async {
            await pumpThemed(
                tester,
                AppButton(
                    label: 'S',
                    onPressed: () {},
                    variant: AppButtonVariant.secondary),
                brightness: b,
                textScale: s);
            expect(find.byType(OutlinedButton), findsOneWidget);
            await pumpThemed(
                tester,
                AppButton(
                    label: 'T',
                    onPressed: () {},
                    variant: AppButtonVariant.tertiary),
                brightness: b,
                textScale: s);
            expect(find.byType(TextButton), findsOneWidget);
          });

          testWidgets('icône, chargement et expand', (tester) async {
            await pumpThemed(
                tester,
                AppButton(label: 'Ajouter', onPressed: () {}, icon: Icons.add),
                brightness: b,
                textScale: s);
            expect(find.byIcon(Icons.add), findsOneWidget);

            await pumpThemed(
                tester, AppButton(label: 'Chargement', onPressed: () {}, loading: true),
                brightness: b, textScale: s);
            expect(find.byType(CircularProgressIndicator), findsOneWidget);
            expect(
                tester
                    .widget<FilledButton>(find.byType(FilledButton))
                    .onPressed,
                isNull);

            await pumpThemed(
                tester, AppButton(label: 'Large', onPressed: () {}, expand: true),
                brightness: b, textScale: s);
            expect(tester.getSize(find.byType(FilledButton)).width, 360);
            expect(tester.takeException(), isNull);
          });
        });

        group('SectionHeader', () {
          testWidgets('titre, trailing et titre long', (tester) async {
            await pumpThemed(
              tester,
              SectionHeader(
                  title: 'Dernières alertes',
                  trailing: TextButton(onPressed: () {}, child: const Text('Tout'))),
              brightness: b,
              textScale: s,
            );
            expect(find.text('Dernières alertes'), findsOneWidget);
            expect(find.text('Tout'), findsOneWidget);

            await pumpThemed(tester, SectionHeader(title: 'A' * 80),
                brightness: b, textScale: s);
            expect(tester.takeException(), isNull);
          });

          testWidgets('Semantics header', (tester) async {
            final handle = tester.ensureSemantics();
            await pumpThemed(tester, const SectionHeader(title: 'Titre'),
                brightness: b, textScale: s);
            expect(
                tester.getSemantics(find.text('Titre')),
                matchesSemantics(label: 'Titre', isHeader: true));
            handle.dispose();
          });
        });

        group('RiskBadge', () {
          for (final t in ['Risque grave', 'Listeria monocytogenes']) {
            testWidgets('style neutre pour "$t"', (tester) async {
              final handle = tester.ensureSemantics();
              await pumpThemed(tester, RiskBadge(text: t),
                  brightness: b, textScale: s);
              final ctx = tester.element(find.byType(RiskBadge));
              final cs = Theme.of(ctx).colorScheme;
              final icon = tester.widget<Icon>(find.descendant(
                  of: find.byType(RiskBadge), matching: find.byType(Icon)));
              expect(icon.icon, Icons.warning_amber_rounded);
              expect(icon.color, cs.onSurface);
              final text = tester.widget<Text>(find.text(t));
              expect(text.style?.color, cs.onSurface);
              final box = tester.widget<Container>(find.descendant(
                  of: find.byType(RiskBadge),
                  matching: find.byType(Container)));
              final color = (box.decoration! as BoxDecoration).color;
              expect(color, cs.surfaceContainerHighest);
              for (final c in [icon.color, text.style?.color, color]) {
                expect(c, isNot(cs.error));
                expect(c, isNot(ctx.riskColors.grave));
              }
              expect(find.bySemanticsLabel('Danger : $t'), findsOneWidget);
              handle.dispose();
              expect(tester.takeException(), isNull);
            });
          }

          testWidgets('texte long entier, 320 px et 200 %', (tester) async {
            final long = ('risque chimique, ' * 12).substring(0, 199);
            await pumpThemed(
                tester, SingleChildScrollView(child: RiskBadge(text: long)),
                brightness: b, textScale: 2, width: 320);
            final text = tester.widget<Text>(find.text(long));
            expect(text.maxLines, isNull);
            expect(text.overflow, isNull);
            expect(tester.takeException(), isNull);
          });
        });

        group('AppChip', () {
          testWidgets('sélectionnable : FilterChip', (tester) async {
            bool? value;
            await pumpThemed(
                tester,
                AppChip(
                    label: 'Grave', selected: true, onSelected: (v) => value = v),
                brightness: b,
                textScale: s);
            expect(find.byType(FilterChip), findsOneWidget);
            await tester.tap(find.byType(FilterChip));
            expect(value, false);
          });

          testWidgets('supprimable : Chip', (tester) async {
            var deleted = 0;
            await pumpThemed(
                tester, AppChip(label: '7 jours', onDeleted: () => deleted++),
                brightness: b, textScale: s);
            expect(find.byType(Chip), findsOneWidget);
            await tester.tap(find.byIcon(Icons.cancel));
            expect(deleted, 1);
          });

          testWidgets('statique et avec icône', (tester) async {
            await pumpThemed(tester, const AppChip(label: 'Statique'),
                brightness: b, textScale: s);
            expect(tester.takeException(), isNull);
            await pumpThemed(
                tester,
                AppChip(
                    label: 'Grave',
                    icon: Icons.dangerous_outlined,
                    iconColor: Colors.red,
                    onSelected: (_) {}),
                brightness: b,
                textScale: s);
            expect(find.byIcon(Icons.dangerous_outlined), findsOneWidget);
          });
        });
      });
    }
  }
}
