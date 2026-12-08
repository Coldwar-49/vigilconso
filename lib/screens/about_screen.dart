import 'package:flutter/material.dart';
import 'package:vigiconso/design/design.dart';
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
                    'Version 1.0.0',
                    style: tt.bodyLarge?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _section(
                        'À propos de l\'application',
                        Text(
                          'VigilConso est une application qui vous permet de surveiller et d\'analyser votre consommation quotidienne. Restez informé et prenez le contrôle de vos habitudes de consommation.',
                          style: tt.bodyLarge,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _section(
                        'Contact',
                        SelectableText(
                          'Email: vigilconso@gmail.com\nSite web: www.vigiconso.fr',
                          style: tt.bodyLarge,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _section(
                        'Mentions légales',
                        Text(
                          'Tous droits réservés © 2025 VigilConso\nDéveloppé par VigilConso Team',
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
