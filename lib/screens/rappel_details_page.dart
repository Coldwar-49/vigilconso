import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/utils/display_labels.dart';
import 'package:vigiconso/utils/identification_produits.dart';
import 'package:vigiconso/utils/image_utils.dart';
import 'package:vigiconso/utils/rappel_values.dart';
import 'package:vigiconso/widgets/app_menu.dart';
import 'package:vigiconso/widgets/content_width.dart';
import 'package:vigiconso/providers/favorites_provider.dart';
import 'package:vigiconso/providers/sync_provider.dart';
import 'package:vigiconso/services/favorites_service.dart';
import 'package:vigiconso/widgets/offline_image.dart';
import 'package:vigiconso/services/read_status_service.dart';
import 'package:vigiconso/providers/subscription_provider.dart';

class RappelDetailsPage extends ConsumerStatefulWidget {
  final dynamic rappel;

  const RappelDetailsPage({super.key, required this.rappel});

  @override
  ConsumerState<RappelDetailsPage> createState() => _RappelDetailsPageState();
}

class _RappelDetailsPageState extends ConsumerState<RappelDetailsPage> {
  bool _isFullScreenImage = false;
  String? _fullScreenImageUrl;
  bool _isFavorite = false;
  // Le cœur ne s'anime qu'après un appui, pas à la lecture initiale.
  bool _animateFavorite = false;
  late final PageController _imagePageController;
  int _currentImagePage = 0;

  @override
  void initState() {
    super.initState();
    _imagePageController = PageController();
    _checkFavoriteStatus();
    _markAsRead();
  }

  Future<void> _markAsRead() async {
    final id = ReadStatusService.getRappelId(widget.rappel);
    if (id.isNotEmpty) {
      await ReadStatusService.markAsRead(id);
    }
  }

  Future<void> _checkFavoriteStatus() async {
    final id = FavoritesService.favoriteKey(Map<String, dynamic>.from(widget.rappel));
    final fav = await FavoritesService.isFavorite(id);
    if (mounted) setState(() => _isFavorite = fav);
  }

  @override
  void dispose() {
    _imagePageController.dispose();
    super.dispose();
  }

  Future<void> _toggleFavorite() async {
    final fav = await ref
        .read(favoritesProvider.notifier)
        .toggle(Map<String, dynamic>.from(widget.rappel));
    if (mounted) {
      setState(() {
        _isFavorite = fav;
        _animateFavorite = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isFavorite ? 'Ajouté aux favoris' : 'Retiré des favoris'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _followBrand() async {
    // Dynamic map access: widget.rappel is dynamic, not a typed Rappel.
    final brand = widget.rappel['marque_produit']?.toString() ?? '';
    if (brand.isEmpty) return;
    await ref.read(subscriptionProvider.notifier).addBrand(brand);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Marque "$brand" suivie'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _shareRappel() {
    Share.share(
      buildShareText(widget.rappel),
      subject: widget.rappel['libelle'] ?? 'Produit rappelé',
    );
  }

  /// Ouvre un lien reçu de l'API hors de l'application (http et https seulement)
  /// et le dit si c'est impossible. Pas de `canLaunchUrl` préalable : il répond
  /// false sans déclaration dans le manifeste Android.
  Future<void> _openLink(String url) async {
    var opened = false;
    try {
      final uri = Uri.tryParse(url);
      if (uri != null && (uri.isScheme('http') || uri.isScheme('https'))) {
        opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('Ouverture du lien impossible ($url) : $e');
    }
    if (opened || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Impossible d\'ouvrir le lien.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<String> imageUrls = _extractImageUrls();

    return Scaffold(
      appBar: _isFullScreenImage
          ? null
          : AppBar(
              title: const Text('Détail du rappel'),
              actions: [
                IconButton(
                  icon: _buildFavoriteIcon(),
                  tooltip: _isFavorite ? 'Retirer des favoris' : 'Ajouter aux favoris',
                  onPressed: _toggleFavorite,
                ),
                IconButton(
                  icon: const Icon(Icons.notifications_none_outlined),
                  tooltip: 'Suivre cette marque',
                  onPressed: _followBrand,
                ),
                const AppMenu(),
              ],
            ),
      bottomNavigationBar: _isFullScreenImage ? null : _buildStickyActionBar(),
      body: _isFullScreenImage
          ? _buildFullScreenImage()
          // Toute la fiche reste copiable, sans champs de texte trop petits
          // pour être touchés.
          : SelectionArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: ContentWidth(child: _buildBody(imageUrls)),
              ),
            ),
    );
  }

  Widget _buildFavoriteIcon() {
    return AnimatedSwitcher(
      duration: _animateFavorite && !reduceMotionOf(context)
          ? kFadeDuration
          : Duration.zero,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.8, end: 1).animate(animation),
          child: child,
        ),
      ),
      child: Icon(
        _isFavorite ? Icons.favorite : Icons.favorite_border,
        key: ValueKey(_isFavorite),
        color: _isFavorite ? Theme.of(context).colorScheme.primary : null,
      ),
    );
  }

  Widget _buildBody(List<String> imageUrls) {
    final lots = _buildLotsSection();
    final blocks = <Widget>[
      _buildImagesSection(imageUrls),
      _buildHeaderSection(),
      _buildRiskSection(),
      _buildConsumerActions(),
      _buildProductInfoSection(),
      if (lots != null) lots,
      _buildDatesSection(),
      _buildDistributorsSection(),
      _buildContactInfo(),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < blocks.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.lg),
          blocks[i],
        ],
      ],
    );
  }

  List<String> _extractImageUrls() =>
      ImageUtils.extractImageUrls(widget.rappel['liens_vers_les_images']);

  Widget _buildFullScreenImage() {
    return Stack(
      children: [
        GestureDetector(
          onTap: () => setState(() => _isFullScreenImage = false),
          child: Container(
            color: Colors.black,
            width: double.infinity,
            height: double.infinity,
            child: Center(
              child: _fullScreenImageUrl != null
                  ? _buildNetworkImageWithFallback(
                      _fullScreenImageUrl!,
                      fit: BoxFit.contain,
                      semanticLabel: 'Photo du produit',
                      hasError: (context) => Center(
                        child: Text(
                          'Image indisponible',
                          style: Theme.of(context)
                              .textTheme
                              .bodyLarge
                              ?.copyWith(color: Colors.white),
                        ),
                      ),
                    )
                  : const SizedBox(),
            ),
          ),
        ),
        Positioned(
          top: MediaQuery.paddingOf(context).top + AppSpacing.sm,
          right: AppSpacing.lg,
          child: IconButton.filledTonal(
            icon: const Icon(Icons.close),
            tooltip: 'Fermer',
            constraints: const BoxConstraints(
              minWidth: AppSpacing.xxxl,
              minHeight: AppSpacing.xxxl,
            ),
            onPressed: () => setState(() => _isFullScreenImage = false),
          ),
        ),
      ],
    );
  }

  Widget _buildImagesSection(List<String> imageUrls) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    // Placeholder si aucune image
    if (imageUrls.isEmpty) {
      return Container(
        height: 200,
        width: double.infinity,
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Center(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.image_not_supported, size: 50, color: cs.outline),
            const SizedBox(height: AppSpacing.sm),
            Text('Aucune image disponible', style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
          ]),
        ),
      );
    }

    return Column(children: [
      // Conteneur image pleine largeur
      Container(
        width: double.infinity,
        height: 280,
        decoration: BoxDecoration(
          color: cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        clipBehavior: Clip.hardEdge,
        child: imageUrls.length == 1
            // Image unique — centrée, visible en entier
            ? _buildEnlargeableImage(imageUrls, 0)
            // Plusieurs images — PageView centré
            : PageView.builder(
                controller: _imagePageController,
                itemCount: imageUrls.length,
                onPageChanged: (i) => setState(() => _currentImagePage = i),
                itemBuilder: (_, i) => _buildEnlargeableImage(imageUrls, i),
              ),
      ),
      // Indicateur de pages (points) si plusieurs images
      if (imageUrls.length > 1) ...[
        const SizedBox(height: AppSpacing.md),
        ExcludeSemantics(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(imageUrls.length, (i) => AnimatedContainer(
              duration: reduceMotionOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
              width: _currentImagePage == i ? 14 : 7,
              height: 7,
              decoration: BoxDecoration(
                color: _currentImagePage == i ? cs.primary : cs.outline,
                borderRadius: BorderRadius.circular(AppRadius.xs),
              ),
            )),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Image ${_currentImagePage + 1} / ${imageUrls.length}  •  appuyez pour agrandir',
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          textAlign: TextAlign.center,
        ),
      ] else
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.sm),
          child: Text(
            'Appuyez sur l\'image pour l\'agrandir',
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
        ),
    ]);
  }

  /// Image de la galerie : un appui l'ouvre en plein écran.
  Widget _buildEnlargeableImage(List<String> urls, int i) {
    final outline = Theme.of(context).colorScheme.outline;
    void enlarge() => setState(() {
          _fullScreenImageUrl = urls[i];
          _isFullScreenImage = true;
        });
    return Semantics(
      container: true,
      button: true,
      label: 'Photo du produit ${i + 1} sur ${urls.length}, agrandir',
      excludeSemantics: true,
      onTap: enlarge,
      child: GestureDetector(
        onTap: enlarge,
        child: _buildNetworkImageWithFallback(
          urls[i],
          fit: BoxFit.contain,
          hasError: (ctx) => Center(
              child:
                  Icon(Icons.image_not_supported, size: 50, color: outline)),
        ),
      ),
    );
  }

  Widget _buildNetworkImageWithFallback(
    String url, {
    BoxFit fit = BoxFit.cover,
    String? semanticLabel,
    required Widget Function(BuildContext) hasError,
  }) {
    return OfflineImage(
      url,
      fit: fit,
      semanticLabel: semanticLabel,
      errorBuilder: hasError,
    );
  }

  Widget _buildSectionCard({required String title, required Widget content, Color? cardColor}) {
    return AppCard(
      color: cardColor,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SectionHeader(title: title, compact: true),
        const Divider(),
        content,
      ]),
    );
  }

  /// Section dates clés — toujours affichée, valeurs nulles → 'Non spécifié'
  Widget _buildDatesSection() {
    return _buildSectionCard(
      title: 'Dates clés',
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDateRow('Publié', 'date_publication'),
          _buildDateRow(
              'Début de commercialisation', 'date_debut_commercialisation'),
          _buildDateRow(
              'Fin de commercialisation', 'date_date_fin_commercialisation'),
          _buildDateRow(
              'Fin de rappel', 'date_de_fin_de_la_procedure_de_rappel'),
        ],
      ),
    );
  }

  Widget _buildDateRow(String label, String field) =>
      _buildInfoRow(label, formatDisplayDate(widget.rappel[field]));

  /// Lots, codes-barres et dates de chaque produit, tirés de
  /// `identification_produits`, et lien vers la liste jointe à la fiche (le
  /// texte d'un lot y renvoie souvent) ; masquée si les deux champs sont vides.
  Widget? _buildLotsSection() {
    final products =
        parseIdentificationProduits(widget.rappel['identification_produits']);
    final listUrl =
        (widget.rappel['lien_vers_la_liste_des_produits']?.toString() ?? '')
            .trim();
    if (products.isEmpty && listUrl.isEmpty) return null;
    final offline = ref.watch(syncControllerProvider).offline;
    return _buildSectionCard(
      title: 'Lots concernés',
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < products.length; i++) ...[
            if (i > 0) const Divider(),
            for (final line in products[i])
              _buildInfoRow(line.label, line.value),
          ],
          if (listUrl.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: 'Liste des produits',
              variant: AppButtonVariant.secondary,
              icon: Icons.open_in_new,
              onPressed: offline ? null : () => _openLink(listUrl),
            ),
          ],
        ],
      ),
    );
  }

  /// Sticky action bar at the bottom of the screen.
  /// Primary action: Voir la fiche officielle (lien_vers_la_fiche_rappel est une
  /// URL complète ; reference_fiche n'existe pas dans l'API v2)
  /// Secondary: Télécharger affichette PDF (if URL present)
  /// Share: via share_plus
  Widget _buildStickyActionBar() {
    final officialUrl = widget.rappel['lien_vers_la_fiche_rappel']?.toString() ?? '';
    final pdfUrl = widget.rappel['lien_vers_affichette_pdf']?.toString() ?? '';
    final offline = ref.watch(syncControllerProvider).offline;
    final cs = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border(top: BorderSide(color: cs.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg, vertical: AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (offline)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Text(
                    'Liens disponibles avec une connexion',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ),
              Row(
                children: [
                  // Voir la fiche officielle — primary action
                  Expanded(
                    child: AppButton(
                      label: 'Fiche officielle',
                      icon: Icons.open_in_new,
                      onPressed: (officialUrl.isEmpty || offline)
                          ? null
                          : () => _openLink(officialUrl),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  // Télécharger PDF — shown only if URL available
                  if (pdfUrl.isNotEmpty) ...[
                    IconButton.outlined(
                      icon: const Icon(Icons.picture_as_pdf_outlined),
                      tooltip: 'Affichette PDF',
                      onPressed: offline ? null : () => _openLink(pdfUrl),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  IconButton.outlined(
                    icon: const Icon(Icons.share_outlined),
                    tooltip: 'Partager',
                    onPressed: _shareRappel,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderSection() {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.rappel['libelle'] ?? 'Produit non spécifié',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.sm),
          _buildInfoRow('Marque', widget.rappel['marque_produit']),
          _buildInfoRow('Référence', widget.rappel['modeles_ou_references']),
        ],
      ),
    );
  }

  Widget _buildProductInfoSection() {
    final packaging =
        (widget.rappel['conditionnements']?.toString() ?? '').trim();
    return _buildSectionCard(
      title: 'Informations produit',
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoRow(
              'Catégorie',
              categoryLabel(
                  widget.rappel['categorie_produit']?.toString() ?? '')),
          _buildInfoRow('Sous-catégorie', widget.rappel['sous_categorie_produit']),
          if (packaging.isNotEmpty)
            _buildInfoRow('Conditionnement', packaging),
          _buildInfoRow('Conservation', widget.rappel['temperature_conservation']),
        ],
      ),
    );
  }

  Widget _buildDistributorsSection() {
    return _buildSectionCard(
      title: 'Distributeurs',
      content: _buildInfoRow('Distributeur', widget.rappel['distributeurs']),
    );
  }

  Widget _buildRiskSection() {
    final risques = splitRappelValues(widget.rappel['risques_encourus']);

    final descComp = (widget.rappel['description_complementaire_risque'] ?? '').toString().trim();

    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return _buildSectionCard(
      title: 'Risque identifié',
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (risques.isEmpty)
            Text('Information non disponible',
                style: tt.bodyLarge?.copyWith(color: cs.onSurfaceVariant))
          else
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: risques.map((r) => RiskBadge(text: _capitalize(r))).toList(),
            ),
          const SizedBox(height: AppSpacing.sm),
          _buildInfoRow('Motif du rappel', widget.rappel['motif_rappel']),
          if (descComp.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Text(descComp, style: tt.bodyLarge),
            ),
        ],
      ),
    );
  }

  String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  Widget _buildConsumerActions() {
    final actionsList = splitRappelValues(
        widget.rappel['conduites_a_tenir_par_le_consommateur']);
    // Consignes médicales (symptômes, consultation) : toujours en entier.
    // L'API marque les paragraphes par « ¤ ».
    final healthAdvice =
        splitRappelValues(widget.rappel['preconisations_sanitaires'])
            .map((advice) => advice.replaceAll('¤', '\n').trim())
            .where((advice) => advice.isNotEmpty)
            .toList();

    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return _buildSectionCard(
      title: 'Consignes de sécurité',
      cardColor: cs.primaryContainer,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (actionsList.isEmpty && healthAdvice.isEmpty)
            Text('Information non disponible',
                style: tt.bodyLarge?.copyWith(color: cs.onPrimaryContainer))
          else
            ...actionsList.map(
              (action) => Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ExcludeSemantics(
                      child: Icon(Icons.check_circle_outline,
                          size: 20, color: cs.onPrimaryContainer),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        _capitalize(action),
                        style: tt.bodyLarge?.copyWith(color: cs.onPrimaryContainer),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (healthAdvice.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text('Préconisations sanitaires :',
                style: tt.bodySmall?.copyWith(color: cs.onPrimaryContainer)),
            for (final advice in healthAdvice)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Text(
                  _capitalize(advice),
                  style: tt.bodyLarge?.copyWith(color: cs.onPrimaryContainer),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildContactInfo() {
    return _buildSectionCard(
      title: 'Informations complémentaires',
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoRow('Contact', widget.rappel['numero_contact']),
          _buildInfoRow('Compensation', widget.rappel['modalites_de_compensation']),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, dynamic value) {
    String textValue;
    if (value == null) {
      textValue = 'Non spécifié';
    } else if (value is List) {
      final joined = value.join(', ');
      textValue = joined.isEmpty ? 'Non spécifié' : joined;
    } else {
      final str = value.toString();
      textValue = str.isEmpty ? 'Non spécifié' : str;
    }
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label :', style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
          const SizedBox(height: AppSpacing.xxs),
          Text(textValue, style: tt.bodyLarge),
        ],
      ),
    );
  }
}
