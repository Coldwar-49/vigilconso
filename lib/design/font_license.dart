import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Ajoute la licence SIL OFL de la police Inter (embarquée, D-05)
/// à la page des licences de l'app.
void registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(const ['Inter'], text);
  });
}
