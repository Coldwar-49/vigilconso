import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/design/app_theme.dart';
import 'package:vigiconso/design/font_license.dart';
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
  registerFontLicenses();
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

  // Détermine si l'onboarding a déjà été affiché
  final onboardingShown = prefs.getBool('onboarding_shown') ?? false;

  runApp(
    ProviderScope(
      child: RappelConsoApp(showOnboarding: !onboardingShown),
    ),
  );

  // Au 1er lancement : demande la permission de notifications, après le
  // premier affichage pour ne jamais bloquer le démarrage sur la réponse.
  final alreadyRequested = prefs.getBool('notifications_requested') ?? false;
  if (!alreadyRequested) {
    await prefs.setBool('notifications_requested', true);
    try {
      await NotificationService.subscribe();
    } catch (_) {
      // non bloquant
    }
  }
}

class RappelConsoApp extends StatelessWidget {
  final bool showOnboarding;
  const RappelConsoApp({super.key, this.showOnboarding = false});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VigilConso',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('fr', 'FR')],
      themeMode: ThemeMode.system,

      theme: AppTheme.light,
      darkTheme: AppTheme.dark,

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

