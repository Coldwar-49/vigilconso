import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/screens/main_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _ctrl = PageController();
  int _currentPage = 0;

  static const _pages = [
    _OnboardingPage(
      icon: Icons.shield_outlined,
      accentIndex: 0,
      title: 'Bienvenue sur VigilConso',
      description: 'Restez informé en temps réel des rappels de produits publiés par les autorités françaises. Votre sécurité est notre priorité.',
    ),
    _OnboardingPage(
      icon: Icons.qr_code_scanner,
      accentIndex: 1,
      title: 'Scannez vos produits',
      description: 'Utilisez le scanner de code-barres pour vérifier instantanément si un produit que vous possédez fait l\'objet d\'un rappel.',
    ),
    _OnboardingPage(
      icon: Icons.notifications_active_outlined,
      accentIndex: 2,
      title: 'Alertes instantanées',
      description: 'Activez les notifications pour être alerté dès qu\'un nouveau rappel est publié — sans avoir à ouvrir l\'application.',
    ),
  ];

  Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_shown', true);
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MainScreen()),
      );
    }
  }

  void _nextPage() {
    if (reduceMotionOf(context)) {
      _ctrl.jumpToPage(_currentPage + 1);
      return;
    }
    _ctrl.nextPage(
        duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isLast = _currentPage == _pages.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          // Bouton passer
          Align(
            alignment: Alignment.topRight,
            child: AppButton(
              label: 'Passer',
              variant: AppButtonVariant.tertiary,
              onPressed: _finish,
            ),
          ),
          // Pages
          Expanded(
            child: PageView.builder(
              controller: _ctrl,
              itemCount: _pages.length,
              onPageChanged: (i) => setState(() => _currentPage = i),
              itemBuilder: (_, i) => _buildPage(_pages[i]),
            ),
          ),
          // Indicateurs de page
          Semantics(
            container: true,
            label: 'Page ${_currentPage + 1} sur ${_pages.length}',
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_pages.length, (i) => AnimatedContainer(
                duration: reduceMotionOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                width: _currentPage == i ? 24 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: _currentPage == i ? cs.primary : cs.outline,
                  borderRadius: BorderRadius.circular(AppRadius.xs),
                ),
              )),
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
          // Bouton suivant / commencer
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
            child: AppButton(
              label: isLast ? 'Commencer' : 'Suivant',
              expand: true,
              onPressed: isLast ? _finish : _nextPage,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
        ]),
      ),
    );
  }

  Widget _buildPage(_OnboardingPage page) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final color = AppColors.accent(page.accentIndex, Theme.of(context).brightness);
    // Centré tant que la page tient, défilable sinon (texte agrandi).
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 120, height: 120,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(page.icon, size: 60, color: color),
          ),
          const SizedBox(height: AppSpacing.xxxl),
          Semantics(
            container: true,
            header: true,
            child: Text(
              page.title,
              style: tt.titleLarge,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            page.description,
            style: tt.bodyLarge?.copyWith(color: cs.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
        ]),
      ),
    );
  }
}

class _OnboardingPage {
  final IconData icon;
  final int accentIndex;
  final String title;
  final String description;
  const _OnboardingPage({required this.icon, required this.accentIndex, required this.title, required this.description});
}
