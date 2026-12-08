import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/models/sync_status.dart';
import 'package:vigiconso/providers/navigation_provider.dart';
import 'package:vigiconso/providers/sync_provider.dart';
import 'package:vigiconso/widgets/first_launch_offline_view.dart';
import 'package:vigiconso/screens/home_screen.dart' as custom;
import 'package:vigiconso/screens/categories_screen.dart';
import 'package:vigiconso/screens/favorites_screen.dart';
import 'package:vigiconso/screens/alertes_screen.dart';
import 'package:vigiconso/screens/barcode_scanner.dart';
import 'package:vigiconso/services/alerts_notifier.dart';

class MainScreen extends ConsumerStatefulWidget {
  const MainScreen({super.key});

  @override
  ConsumerState<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends ConsumerState<MainScreen> {
  Widget _gate(String title, SyncStatus status) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: FirstLaunchOfflineView(
          onRetry: () =>
              ref.read(syncControllerProvider.notifier).sync(force: true),
          retrying: status.phase == SyncPhase.syncing,
        ),
      );

  /// Le nombre seul ne dit rien à l'oreille.
  Widget _badgeLabel(int count) => Text(
        '$count',
        semanticsLabel:
            count == 1 ? '1 nouvelle alerte' : '$count nouvelles alertes',
      );

  @override
  Widget build(BuildContext context) {
    final nav = ref.watch(navigationProvider);
    // Toute arrivée sur l'Accueil (barre ou demande d'un écran) vide son badge.
    ref.listen(navigationProvider, (prev, next) {
      if (next.tab == kHomeTabIndex) newAlertsNotifier.value = 0;
    });
    // D-08 : gate uniquement sans connectivité, base vide et jamais synchronisé.
    // Favoris et Alertes (données utilisateur locales) ne sont jamais bloqués.
    final status = ref.watch(syncControllerProvider);
    final gated = status.needsFirstSync;
    final screens = <Widget>[
      gated ? _gate('Accueil', status) : const custom.HomeScreen(),
      gated ? _gate('Rappels', status) : const CategoriesScreen(),
      const FavoritesScreen(),
      const AlertesScreen(),
      gated ? _gate('Scanner', status) : const BarcodeScannerPage(),
    ];
    return Scaffold(
      body: IndexedStack(
        index: nav.tab,
        children: screens,
      ),
      bottomNavigationBar: ValueListenableBuilder<int>(
        valueListenable: newAlertsNotifier,
        builder: (context, newCount, _) => NavigationBar(
          selectedIndex: nav.tab,
          onDestinationSelected: (index) =>
              ref.read(navigationProvider.notifier).selectTab(index),
          destinations: [
            NavigationDestination(
              icon: Badge(
                isLabelVisible: newCount > 0,
                label: _badgeLabel(newCount),
                child: const Icon(Icons.home_outlined),
              ),
              selectedIcon: Badge(
                isLabelVisible: newCount > 0,
                label: _badgeLabel(newCount),
                child: const Icon(Icons.home),
              ),
              label: 'Accueil',
            ),
            const NavigationDestination(
              icon: Icon(Icons.list_alt_outlined),
              selectedIcon: Icon(Icons.list_alt),
              label: 'Rappels',
            ),
            const NavigationDestination(
              icon: Icon(Icons.favorite_outline),
              selectedIcon: Icon(Icons.favorite),
              label: 'Favoris',
            ),
            const NavigationDestination(
              icon: Icon(Icons.notifications_none_outlined),
              selectedIcon: Icon(Icons.notifications),
              label: 'Alertes',
            ),
            const NavigationDestination(
              icon: Icon(Icons.qr_code_scanner_outlined),
              selectedIcon: Icon(Icons.qr_code_scanner),
              label: 'Scanner',
            ),
          ],
        ),
      ),
    );
  }
}
