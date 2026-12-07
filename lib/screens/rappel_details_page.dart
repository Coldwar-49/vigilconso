import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/utils/image_utils.dart';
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
      setState(() => _isFavorite = fav);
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
    final title = widget.rappel['libelle'] ?? 'Produit rappelé';
    final brand = widget.rappel['marque_produit'] ?? widget.rappel['nom_marque'] ?? '';
    final officialUrl = widget.rappel['lien_vers_la_fiche_rappel']?.toString() ?? '';
    final rawRisques = widget.rappel['risques_encourus'];
    String risques = '';
    if (rawRisques is String) risques = rawRisques.split(RegExp(r'[|,]')).first.trim();

    final buffer = StringBuffer();
    buffer.writeln('🚨 Rappel produit : $title');
    if (brand.isNotEmpty) buffer.writeln('Marque : $brand');
    if (risques.isNotEmpty) buffer.writeln('Risque : $risques');
    if (officialUrl.isNotEmpty) buffer.writeln('\nFiche officielle :');
    if (officialUrl.isNotEmpty) buffer.writeln(officialUrl);
    buffer.writeln('\nVia VigilConso');

    Share.share(buffer.toString(), subject: title);
  }

  /// Opens the official recall page using the full URL from lien_vers_la_fiche_rappel.
  /// (reference_fiche is null/absent in v2 API — do NOT use it to construct a URL)
  Future<void> _openOfficialPage() async {
    final officialUrl = widget.rappel['lien_vers_la_fiche_rappel']?.toString() ?? '';
    if (officialUrl.isEmpty) return;
    final uri = Uri.parse(officialUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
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
                  icon: Icon(
                    _isFavorite ? Icons.favorite : Icons.favorite_border,
                    color: _isFavorite ? Theme.of(context).colorScheme.primary : null,
                  ),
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
          : SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: ContentWidth(child: _buildBody(imageUrls)),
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
                      hasError: (context) => Center(
                        child: Text(
                          'Image non disponible',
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
            ? GestureDetector(
                onTap: () => setState(() {
                  _fullScreenImageUrl = imageUrls[0];
                  _isFullScreenImage = true;
                }),
                child: _buildNetworkImageWithFallback(
                  imageUrls[0],
                  fit: BoxFit.contain,
                  hasError: (ctx) => Center(child: Icon(Icons.image_not_supported, size: 50, color: cs.outline)),
                ),
              )
            // Plusieurs images — PageView centré
            : PageView.builder(
                controller: _imagePageController,
                itemCount: imageUrls.length,
                onPageChanged: (i) => setState(() => _currentImagePage = i),
                itemBuilder: (_, i) => GestureDetector(
                  onTap: () => setState(() {
                    _fullScreenImageUrl = imageUrls[i];
                    _isFullScreenImage = true;
                  }),
                  child: _buildNetworkImageWithFallback(
                    imageUrls[i],
                    fit: BoxFit.contain,
                    hasError: (ctx) => Center(child: Icon(Icons.image_not_supported, size: 50, color: cs.outline)),
                  ),
                ),
              ),
      ),
      // Indicateur de pages (points) si plusieurs images
      if (imageUrls.length > 1) ...[
        const SizedBox(height: AppSpacing.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(imageUrls.length, (i) => AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
            width: _currentImagePage == i ? 14 : 7,
            height: 7,
            decoration: BoxDecoration(
              color: _currentImagePage == i ? cs.primary : cs.outline,
              borderRadius: BorderRadius.circular(AppRadius.xs),
            ),
          )),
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

  Widget _buildNetworkImageWithFallback(
    String url, {
    BoxFit fit = BoxFit.cover,
    required Widget Function(BuildContext) hasError,
  }) {
    return OfflineImage(
      url,
      fit: fit,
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
          _buildInfoRow('Publié', widget.rappel['date_publication']),
          _buildInfoRow('Début de commercialisation', widget.rappel['date_debut_commercialisation']),
          _buildInfoRow('Fin de commercialisation', widget.rappel['date_date_fin_commercialisation']),
          _buildInfoRow('Fin de rappel', widget.rappel['date_de_fin_de_la_procedure_de_rappel']),
        ],
      ),
    );
  }

  /// Section lots concernés — masquée si conditionnements est absent/vide (per CONTEXT.md)
  Widget? _buildLotsSection() {
    final lots = widget.rappel['conditionnements']?.toString() ?? '';
    if (lots.isEmpty) return null;
    return _buildSectionCard(
      title: 'Lots concernés',
      content: Text(lots, style: Theme.of(context).textTheme.bodyLarge),
    );
  }

  /// Sticky action bar at the bottom of the screen.
  /// Primary action: Voir la fiche officielle (uses lien_vers_la_fiche_rappel — full URL)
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
                      onPressed:
                          (officialUrl.isEmpty || offline) ? null : _openOfficialPage,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  // Télécharger PDF — shown only if URL available
                  if (pdfUrl.isNotEmpty) ...[
                    IconButton.outlined(
                      icon: const Icon(Icons.picture_as_pdf_outlined),
                      tooltip: 'Affichette PDF',
                      onPressed: offline
                          ? null
                          : () async {
                              final uri = Uri.parse(pdfUrl);
                              if (await canLaunchUrl(uri)) {
                                await launchUrl(uri,
                                    mode: LaunchMode.externalApplication);
                              }
                            },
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
    // Pas de ligne « Conditionnement » : la clé `conditionements` n'existe pas dans
    // l'API (schéma vérifié le 2026-12-07) ; la donnée est dans « Lots concernés ».
    return _buildSectionCard(
      title: 'Informations produit',
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoRow('Catégorie', widget.rappel['categorie_produit']),
          _buildInfoRow('Sous-catégorie', widget.rappel['sous_categorie_produit']),
          _buildInfoRow('DDM', _extractDDM(widget.rappel['identification_produits'])),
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
    // Découpe par | ou , pour gérer les valeurs multiples de l'API
    final rawRisques = widget.rappel['risques_encourus'];
    List<String> risques = [];
    if (rawRisques is String && rawRisques.trim().isNotEmpty) {
      risques = rawRisques
          .split(RegExp(r'[|,]'))
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    } else if (rawRisques is List) {
      risques = rawRisques.whereType<String>().map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    }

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
    final dynamic actions = widget.rappel['conduites_a_tenir_par_le_consommateur'];
    List<String> actionsList;

    if (actions == null) {
      actionsList = [];
    } else if (actions is String) {
      actionsList = actions.trim().isNotEmpty
          ? actions.split(RegExp(r'[|,]')).map((e) => e.trim()).where((e) => e.isNotEmpty).toList()
          : [];
    } else if (actions is List) {
      actionsList = actions.whereType<String>().map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    } else {
      actionsList = [];
    }

    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return _buildSectionCard(
      title: 'Consignes de sécurité',
      cardColor: cs.primaryContainer,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (actionsList.isEmpty)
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
          SelectableText(textValue, style: tt.bodyLarge),
        ],
      ),
    );
  }

  String _extractDDM(dynamic identification) {
    // L'API peut retourner une String, une List, ou null
    String text;
    if (identification == null) return 'Non disponible';
    if (identification is List) {
      text = identification.join(' ');
    } else {
      text = identification.toString();
    }
    if (text.trim().isEmpty) return 'Non disponible';

    final ddmMatches = RegExp(r'date de durabilité minimale\$([\d-]+)')
        .allMatches(text);
    if (ddmMatches.isNotEmpty) {
      return ddmMatches.map((m) => m.group(1)).join(', ');
    }

    final dateMatches =
        RegExp(r'\b(\d{2}[/-]\d{2}[/-]\d{4}|\d{4}[/-]\d{2}[/-]\d{2})\b')
            .allMatches(text);
    if (dateMatches.isNotEmpty) {
      return dateMatches.map((m) => m.group(0)).join(', ');
    }

    return 'Non disponible';
  }
}
