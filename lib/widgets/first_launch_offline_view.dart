// D-08 — état vide au premier lancement sans réseau.
import 'package:flutter/material.dart';
import 'package:vigiconso/design/design.dart';

class FirstLaunchOfflineView extends StatelessWidget {
  const FirstLaunchOfflineView({
    super.key,
    required this.onRetry,
    this.retrying = false,
  });

  final VoidCallback onRetry;
  final bool retrying;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.xl),
              decoration: BoxDecoration(
                color: cs.errorContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.wifi_off_rounded,
                  size: 48, color: cs.onErrorContainer),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              'Connectez-vous une première fois pour télécharger les rappels',
              style: tt.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700, color: cs.onSurface),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'La synchronisation reprendra automatiquement au retour du réseau.',
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              label: 'Réessayer',
              icon: Icons.refresh,
              loading: retrying,
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}
