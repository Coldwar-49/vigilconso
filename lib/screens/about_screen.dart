import 'package:flutter/material.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/utils/constants.dart';
import 'package:vigiconso/widgets/app_menu.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('À propos'),
        actions: const [AppMenu()],
      ),
      body: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Remplacement de l'image par un logo généré via Icon
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: cs.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    child: Center(
                      child: Icon(
                        Icons.visibility,
                        size: 60,
                        color: cs.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text('VigilConso', style: tt.titleLarge),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Version ${AppConstants.appVersion}',
                    style: tt.bodyLarge?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _section(
                        'À propos de l\'application',
                        Text(
                          'VigilConso vous informe des rappels de produits en France. Recherchez un produit, scannez son code-barres et suivez des marques ou des catégories pour être alerté. Données publiques RappelConso ; application non officielle.',
                          style: tt.bodyLarge,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _section(
                        'Contact',
                        SelectableText(
                          'E-mail : vigilconso@gmail.com',
                          style: tt.bodyLarge,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _section(
                        'Mentions légales',
                        Text(
                          'Tous droits réservés © 2025 VigilConso\nDéveloppé par l\'équipe VigilConso',
                          style: tt.bodyLarge,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _section(String title, Widget text) => AppCard(
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(title: title, compact: true),
            const SizedBox(height: AppSpacing.sm),
            text,
          ],
        ),
      );
}
