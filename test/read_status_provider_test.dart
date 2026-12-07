// Tests du statut de lecture observable (D-08).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/providers/read_status_provider.dart';
import 'package:vigiconso/services/read_status_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ReadStatusService.revision.value = 0;
  });

  test('markAsRead sur un id absent incrémente revision', () async {
    await ReadStatusService.markAsRead('X');
    expect(ReadStatusService.revision.value, 1);
  });

  test('un id déjà lu ou vide ne change pas revision', () async {
    await ReadStatusService.markAsRead('X');
    await ReadStatusService.markAsRead('X');
    await ReadStatusService.markAsRead('');
    expect(ReadStatusService.revision.value, 1);
  });

  test('readIdsProvider se recalcule après markAsRead', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.listen(readIdsProvider, (_, __) {});
    expect(await container.read(readIdsProvider.future), isEmpty);

    await ReadStatusService.markAsRead('X');
    await Future<void>.delayed(Duration.zero);

    expect(await container.read(readIdsProvider.future), contains('X'));
  });

  test('après dispose, markAsRead ne lève pas', () async {
    final container = ProviderContainer();
    container.listen(readIdsProvider, (_, __) {});
    await container.read(readIdsProvider.future);
    container.dispose();

    await expectLater(ReadStatusService.markAsRead('Y'), completes);
  });
}
