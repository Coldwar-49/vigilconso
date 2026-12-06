import 'package:vigiconso/data/local_rappel_store.dart';

/// Inerte hors plateformes dart:io (web).
class WidgetSync {
  WidgetSync._();

  static Future<void> refresh(LocalRappelStore store) async {}
  static Future<Uri?> initialLink() async => null;
  static Stream<Uri?> clicks() => const Stream<Uri?>.empty();
}
