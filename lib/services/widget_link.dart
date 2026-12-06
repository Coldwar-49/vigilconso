/// Lien de clic du widget (T-5-01) : analysé strictement, jamais utilisé
/// comme URL.
sealed class WidgetLink {
  const WidgetLink();
}

class WidgetLinkRappel extends WidgetLink {
  const WidgetLinkRappel(this.id);
  final int id;
}

class WidgetLinkHome extends WidgetLink {
  const WidgetLinkHome();
}

final RegExp _idPattern = RegExp(r'^[0-9]{1,9}$');

WidgetLink? parseWidgetLink(Uri? uri) {
  if (uri == null || uri.scheme != 'vigilconso') return null;
  if (uri.host == 'home') return const WidgetLinkHome();
  if (uri.host == 'rappel') {
    final raw = uri.queryParameters['id'];
    if (raw == null || !_idPattern.hasMatch(raw)) return null;
    final id = int.parse(raw);
    if (id <= 0) return null;
    return WidgetLinkRappel(id);
  }
  return null;
}
