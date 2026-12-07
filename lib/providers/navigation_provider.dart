// Navigation partagée entre onglets (HOME-04) : l'accueil peut ouvrir Alertes > Fil ou Abonnements.
import 'package:flutter_riverpod/flutter_riverpod.dart';

const int kHomeTabIndex = 0;
const int kAlertesTabIndex = 3;

enum AlertesSubTab { fil, abonnements } // index = position dans le TabBar

class NavigationRequest {
  const NavigationRequest(
      {required this.tab, this.alertesSubTab, required this.sequence});
  final int tab;
  final AlertesSubTab? alertesSubTab;
  final int sequence; // permet de redemander la même destination
}

class NavigationController extends Notifier<NavigationRequest> {
  @override
  NavigationRequest build() =>
      const NavigationRequest(tab: kHomeTabIndex, sequence: 0);

  void selectTab(int tab) =>
      state = NavigationRequest(tab: tab, sequence: state.sequence + 1);

  void openAlertes(AlertesSubTab sub) => state = NavigationRequest(
      tab: kAlertesTabIndex,
      alertesSubTab: sub,
      sequence: state.sequence + 1);
}

final navigationProvider =
    NotifierProvider<NavigationController, NavigationRequest>(
        NavigationController.new);
