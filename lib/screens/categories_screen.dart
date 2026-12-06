import 'package:flutter/material.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/screens/rappel_screen.dart';
import 'package:vigiconso/utils/constants.dart' as utils;
import 'package:vigiconso/widgets/app_menu.dart';

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final brightness = Theme.of(context).brightness;
    final List<Map<String, dynamic>> categories = [
      {
        'key': 'all',
        'icon': Icons.list_alt,
        'description':
            'Accédez à tous les rappels de produits sans filtrage par catégorie',
      },
      {
        'key': 'alimentation',
        'icon': Icons.restaurant,
        'description':
            'Produits alimentaires, boissons, additifs, compléments...',
      },
      {
        'key': 'automobile',
        'icon': Icons.directions_car,
        'description': 'Véhicules, pièces automobiles, équipements...',
      },
      {
        'key': 'bebe_enfant',
        'icon': Icons.child_care,
        'description':
            'Jouets, vêtements enfants, équipements de puériculture...',
      },
      {
        'key': 'hygiene_beaute',
        'icon': Icons.spa,
        'description': 'Cosmétiques, produits d\'hygiène, parfums...',
      },
      {
        'key': 'vetement_mode',
        'icon': Icons.checkroom,
        'description': 'Vêtements, chaussures, accessoires, bijoux...',
      },
      {
        'key': 'sport_loisirs',
        'icon': Icons.sports_basketball,
        'description': 'Équipements sportifs, jeux, articles de loisirs...',
      },
      {
        'key': 'maison_habitat',
        'icon': Icons.home,
        'description': 'Mobilier, décoration, articles ménagers...',
      },
      {
        'key': 'appareils_outils',
        'icon': Icons.electrical_services,
        'description': 'Électroménager, outillage, appareils divers...',
      },
      {
        'key': 'equipements_communication',
        'icon': Icons.devices,
        'description': 'Téléphones, ordinateurs, accessoires informatiques...',
      },
      {
        'key': 'autres',
        'icon': Icons.more_horiz,
        'description':
            'Produits divers n\'entrant pas dans les autres catégories',
      },
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catégories'),
        elevation: 2,
        actions: const [AppMenu()],
      ),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(
                'Sélectionnez une catégorie',
                style: tt.titleLarge,
              ),
            ),
            ...categories.indexed.map((e) => _buildCategoryCard(
                  context,
                  e.$2['key'],
                  utils.AppConstants.categories[e.$2['key']]!,
                  e.$2['description'],
                  e.$2['icon'],
                  AppColors.accent(e.$1, brightness),
                )),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryCard(
    BuildContext context,
    String categoryKey,
    String title,
    String description,
    IconData icon,
    Color color,
  ) {
    final tt = Theme.of(context).textTheme;
    return AppCard(
      margin: const EdgeInsets.symmetric(
          vertical: AppSpacing.sm, horizontal: AppSpacing.xs),
      padding: const EdgeInsets.all(AppSpacing.lg),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => RappelListScreen(
              categoryKey: categoryKey,
              categoryTitle: title,
            ),
          ),
        );
      },
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(icon,
                color: color, size: 32, semanticLabel: 'Icône de $title'),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  description,
                  style: tt.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_ios),
        ],
      ),
    );
  }
}
