import 'package:flutter/material.dart';
import 'package:vigiconso/design/design.dart';

/// Carte d'activation des notifications, affichée par l'accueil seulement si
/// elles sont désactivées (D-07).
class NotificationsCard extends StatelessWidget {
  const NotificationsCard({
    super.key,
    required this.busy,
    required this.onActivate,
  });

  /// Activation en cours : le bouton est bloqué.
  final bool busy;
  final VoidCallback? onActivate;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return AppCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(Icons.notifications_active_outlined, color: cs.primary),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
                child: Text('Alertes instantanées', style: tt.titleSmall)),
          ]),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Activez les notifications pour être alerté des nouveaux rappels de produits.',
            style: tt.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: busy ? 'Activation...' : 'Activer les notifications',
            icon: Icons.notifications_active,
            loading: busy,
            expand: true,
            onPressed: onActivate,
          ),
        ],
      ),
    );
  }
}
