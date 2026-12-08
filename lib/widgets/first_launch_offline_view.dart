// D-08 — état vide au premier lancement sans réseau.
import 'package:flutter/material.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/widgets/state_message.dart';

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
    return StateMessage(
      icon: Icons.wifi_off_rounded,
      isError: true,
      title: 'Connectez-vous une première fois pour télécharger les rappels',
      message:
          'La synchronisation reprendra automatiquement au retour du réseau.',
      actionLabel: 'Réessayer',
      actionIcon: Icons.refresh,
      actionVariant: AppButtonVariant.primary,
      actionLoading: retrying,
      onAction: onRetry,
    );
  }
}
