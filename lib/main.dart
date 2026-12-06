import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/screens/main_screen.dart';
import 'package:vigiconso/screens/onboarding_screen.dart';
import 'package:vigiconso/services/background_sync.dart';
import 'package:vigiconso/services/subscribe_to_newsletter.dart' show NotificationService;
import 'package:vigiconso/services/subscription_service.dart';
import 'package:vigiconso/services/widget_link_handler.dart';
import 'package:vigiconso/widgets/sync_trigger_host.dart';
import 'package:vigiconso/widgets/widget_link_host.dart';

const String _oneSignalAppId = String.fromEnvironment(
  'ONESIGNAL_APP_ID',
  defaultValue: '', // empty in flutter test — guard below prevents crash
);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_FR');
  // Tâche de fond (mobile uniquement, ne lève jamais). La 1re sync est lancée
  // par SyncTriggerHost après le premier frame, jamais attendue ici (D-09).
  await BackgroundSync.register();

  // Sur mobile : initialise OneSignal. Sur web : ne fait rien.
  // Guard: dart-define returns '' in flutter test — avoid crash
  if (_oneSignalAppId.isNotEmpty) {
    NotificationService.initialize(_oneSignalAppId);
    // ALRT-03: suppress foreground notifications not matching subscriptions.
    // T-3-03: additionalData is only used for matching, never as a URL.
    // Subscriptions are read inside the callback to avoid stale data.
    OneSignal.Notifications.addForegroundWillDisplayListener(
      (OSNotificationWillDisplayEvent event) {
        SubscriptionService.filterForegroundNotification(
          event.notification.additionalData,
          preventDefault: event.preventDefault,
          display: event.notification.display,
        );
      },
    );
  }

  final prefs = await SharedPreferences.getInstance();

  // Au 1er lancement : demande automatiquement la permission de notifications
  final alreadyRequested = prefs.getBool('notifications_requested') ?? false;
  if (!alreadyRequested) {
    await NotificationService.subscribe();
    await prefs.setBool('notifications_requested', true);
  }

  // Détermine si l'onboarding a déjà été affiché
  final onboardingShown = prefs.getBool('onboarding_shown') ?? false;

  runApp(
    ProviderScope(
      child: RappelConsoApp(showOnboarding: !onboardingShown),
    ),
  );
}

class RappelConsoApp extends StatelessWidget {
  final bool showOnboarding;
  const RappelConsoApp({super.key, this.showOnboarding = false});

  // Couleur primaire : rouge sécurité, identitaire pour une app d'alertes
  static const Color _brandRed = Color(0xFFCC1421);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VigilConso',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.system,

      // Thème clair
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _brandRed,
          brightness: Brightness.light,
        ),
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: CupertinoPageTransitionsBuilder(),
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
            TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
            TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
            TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          },
        ),
        cardTheme: CardThemeData(
          elevation: 3,
          shadowColor: Colors.black26,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          elevation: 8,
          shadowColor: Colors.black26,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        ),
      ),

      // Thème sombre
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _brandRed,
          brightness: Brightness.dark,
        ),
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: CupertinoPageTransitionsBuilder(),
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
            TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
            TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
            TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          },
        ),
        cardTheme: CardThemeData(
          elevation: 3,
          shadowColor: Colors.black54,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          elevation: 8,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        ),
      ),

      navigatorKey: appNavigatorKey,
      builder: (context, child) => SyncTriggerHost(
        child: WidgetLinkHost(
          enabled: !showOnboarding,
          child: child ?? const SizedBox.shrink(),
        ),
      ),
      home: showOnboarding ? const OnboardingScreen() : const MainScreen(),
    );
  }
}

