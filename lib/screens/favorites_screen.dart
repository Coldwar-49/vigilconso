import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/providers/favorites_provider.dart';
import 'package:vigiconso/services/favorites_service.dart';
import 'package:vigiconso/screens/rappel_details_page.dart';
import 'package:vigiconso/widgets/content_width.dart';
import 'package:vigiconso/widgets/rappel_card.dart';
import 'package:vigiconso/widgets/shimmer_loading.dart';
import 'package:vigiconso/widgets/state_fade.dart';
import 'package:vigiconso/widgets/state_message.dart';

class FavoritesScreen extends ConsumerStatefulWidget {
  const FavoritesScreen({super.key});
  @override
  ConsumerState<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends ConsumerState<FavoritesScreen> {
  static const _listPadding = EdgeInsets.fromLTRB(
      AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.sm);

  static Widget _separator(BuildContext context, int index) =>
      const SizedBox(height: AppSpacing.sm);

  Future<void> _removeFavorite(String id) async {
    // Le conteneur survit à l'écran, contrairement à ref.
    final container = ProviderScope.containerOf(context, listen: false);
    await FavoritesService.removeFavorite(id);
    container.invalidate(favoritesProvider); // trigger provider rebuild
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Retiré des favoris'),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _removeAll() async {
    final container = ProviderScope.containerOf(context, listen: false);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Vider les favoris'),
        content: const Text(
            'Supprimer tous vos favoris ? Cette action est définitive.'),
        actions: [
          AppButton(
            label: 'Annuler',
            variant: AppButtonVariant.tertiary,
            onPressed: () => Navigator.pop(dialogContext, false),
          ),
          AppButton(
            label: 'Supprimer',
            variant: AppButtonVariant.destructive,
            onPressed: () => Navigator.pop(dialogContext, true),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    final maps = await FavoritesService.getFavorites();
    for (final f in maps) {
      await FavoritesService.removeFavorite(
          FavoritesService.favoriteKey(Map<String, dynamic>.from(f)));
    }
    container.invalidate(favoritesProvider);
  }

  Widget _buildList(List<Map<String, dynamic>> favorites) {
    final cs = Theme.of(context).colorScheme;
    return ListView.separated(
      padding: _listPadding,
      separatorBuilder: _separator,
      itemCount: favorites.length,
      itemBuilder: (_, i) {
        final rappel = favorites[i];
        return RappelCard(
          rappel: rappel,
          // « NON LU » n'a pas de sens sur un favori.
          isRead: true,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => RappelDetailsPage(rappel: rappel)),
          ),
          trailing: IconButton(
            icon: Icon(Icons.favorite, color: cs.primary),
            tooltip: 'Retirer des favoris',
            onPressed: () => _removeFavorite(FavoritesService.favoriteKey(
                Map<String, dynamic>.from(rappel))),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final favoritesAsync = ref.watch(favoritesProvider);
    final count = favoritesAsync.value?.length;
    final (state, content) = favoritesAsync.when<(String, Widget)>(
      loading: () => (
        'loading',
        ListView.separated(
          padding: _listPadding,
          separatorBuilder: _separator,
          itemCount: 4,
          itemBuilder: (_, __) => const RappelCardShimmer(),
        )
      ),
      error: (e, _) {
        debugPrint('Favoris illisibles : $e');
        return (
          'error',
          StateMessage(
            icon: Icons.error_outline,
            isError: true,
            title: 'Impossible de lire vos favoris',
            message: 'Réessayez.',
            actionLabel: 'Réessayer',
            actionIcon: Icons.refresh,
            onAction: () => ref.invalidate(favoritesProvider),
          )
        );
      },
      data: (favorites) => favorites.isEmpty
          ? (
              'empty',
              const StateMessage(
                icon: Icons.favorite_border,
                title: 'Aucun favori pour le moment',
                message: 'Ajoutez des rappels depuis leur page détail.',
              )
            )
          : ('data', _buildList([for (final r in favorites) r.toJson()])),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(count == null ? 'Mes favoris' : 'Mes favoris ($count)'),
        actions: [
          if (count != null && count > 0)
            IconButton(
              icon: const Icon(Icons.delete_sweep),
              tooltip: 'Tout supprimer',
              onPressed: _removeAll,
            ),
        ],
      ),
      body: ContentWidth(
        child: StateFade(stateKey: state, child: content),
      ),
    );
  }
}
