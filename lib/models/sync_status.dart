// OFFL-03 — état de synchronisation partagé (contrôleur de sync + widgets).
enum SyncPhase { idle, syncing, failed }

class SyncStatus {
  const SyncStatus({
    this.lastSuccessAt,
    this.phase = SyncPhase.idle,
    this.offline = false,
    this.noConnectivity = false,
    this.localEmpty = false,
    this.errorMessage,
  });

  /// Dernière synchronisation réussie (UTC).
  final DateTime? lastSuccessAt;
  final SyncPhase phase;

  /// noConnectivity OU dernière sync / requête écran échouée sur erreur réseau.
  final bool offline;

  /// L'OS ne signale aucune interface réseau (sous-ensemble de offline).
  final bool noConnectivity;

  /// La base locale ne contient aucun rappel.
  final bool localEmpty;
  final String? errorMessage;

  /// Garde D-08 : uniquement si l'appareil est réellement déconnecté.
  bool get needsFirstSync =>
      localEmpty && lastSuccessAt == null && noConnectivity;

  SyncStatus copyWith({
    DateTime? lastSuccessAt,
    SyncPhase? phase,
    bool? offline,
    bool? noConnectivity,
    bool? localEmpty,
    String? errorMessage,
    bool clearError = false,
  }) {
    return SyncStatus(
      lastSuccessAt: lastSuccessAt ?? this.lastSuccessAt,
      phase: phase ?? this.phase,
      offline: offline ?? this.offline,
      noConnectivity: noConnectivity ?? this.noConnectivity,
      localEmpty: localEmpty ?? this.localEmpty,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
