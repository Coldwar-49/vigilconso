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
        elevation: 2,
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
                  Text(
                    'VigilConso',
                    style: tt.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Version 1.0.0',
                    style: tt.bodyLarge?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: SectionHeader(title: 'À propos de l\'application'),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'VigilConso est une application qui vous permet de surveiller et d\'analyser votre consommation quotidienne. Restez informé et prenez le contrôle de vos habitudes de consommation.',
                    style: tt.bodyLarge,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: SectionHeader(title: 'Contact'),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SelectableText(
                    'Email: vigilconso@gmail.com\nSite web: www.vigiconso.fr',
                    style: tt.bodyLarge,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: SectionHeader(title: 'Mentions légales'),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Tous droits réservés © 2025 VigilConso\nDéveloppé par VigilConso Team',
                    style: tt.bodyLarge,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
