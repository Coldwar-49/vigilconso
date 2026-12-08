import 'package:flutter/material.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/screens/categories_screen.dart';
import 'package:vigiconso/screens/rappel_screen.dart';
import 'package:vigiconso/utils/constants.dart';
import 'package:vigiconso/widgets/home/category_icons.dart';

/// Largeur minimale d'une entrée et côté de sa tuile (UI-SPEC § 5).
const double kCategoryEntryMinWidth = 72;
const double kCategoryTileSize = 48;

/// Catégories de l'accueil (D-05) : clé, libellé accentué.
const List<({String key, String title})> kHomeCategories = [
  (key: 'alimentation', title: 'Alimentation'),
  (key: 'bebe_enfant', title: 'Bébé'),
  (key: 'automobile', title: 'Automobile'),
  (key: 'equipements_communication', title: 'High-tech'),
  (key: 'maison_habitat', title: 'Maison'),
];

/// Rangée compacte et défilante des catégories, avec un lien vers la liste
/// complète. Aucune hauteur fixe : elle suit la taille du texte.
class CategoriesRow extends StatelessWidget {
  const CategoriesRow({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Catégories',
          trailing: AppButton(
            label: 'Toutes les catégories',
            variant: AppButtonVariant.tertiary,
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const CategoriesScreen())),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final category in kHomeCategories)
                Padding(
                  padding:
                      const EdgeInsetsDirectional.only(end: AppSpacing.sm),
                  child: _CategoryEntry(
                      categoryKey: category.key, title: category.title),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CategoryEntry extends StatelessWidget {
  const _CategoryEntry({required this.categoryKey, required this.title});

  final String categoryKey;
  final String title;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.md),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          // Titre complet, identique à celui ouvert depuis les catégories.
          builder: (_) => RappelListScreen(
              categoryKey: categoryKey,
              categoryTitle: AppConstants.categories[categoryKey]!),
        ),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: kCategoryEntryMinWidth),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: kCategoryTileSize,
                height: kCategoryTileSize,
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(categoryIconFor(categoryKey), color: cs.primary),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(title,
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
