import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vigiconso/services/image_store.dart';
import 'package:vigiconso/services/image_store_provider.dart';
import 'package:vigiconso/utils/image_utils.dart';
import 'package:vigiconso/widgets/offline_image.dart';

String _sha(String url) => sha1.convert(utf8.encode(url)).toString();

http.Response _img([int status = 200, String type = 'image/jpeg']) =>
    http.Response.bytes([1, 2, 3], status, headers: {'content-type': type});

void main() {
  late Directory dir;
  late ImageStore store;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('img_store_');
    store = ImageStore(rootPath: () async => '${dir.path}/rappel_images');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  group('ImageStore', () {
    test('download stores file named sha1(original url) via proxy', () async {
      const url = 'https://a/1.jpg';
      Uri? requested;
      final path = await http.runWithClient(() => store.download(url), () {
        return MockClient((req) async {
          requested = req.url;
          return _img();
        });
      });
      expect(requested.toString(), ImageUtils.proxiedUrl(url));
      expect(path, endsWith(_sha(url)));
      expect(File(path!).existsSync(), isTrue);
      expect(await store.localPath(url), path);
    });

    test('rejects 404, html, oversized, exceptions without leftovers',
        () async {
      final cases = <String, Future<http.Response> Function()>{
        'https://a/404.jpg': () async => _img(404),
        'https://a/html.jpg': () async => _img(200, 'text/html'),
        'https://a/big.jpg': () async => http.Response.bytes(
            Uint8List(ImageStore.maxBytes + 1), 200,
            headers: {'content-type': 'image/jpeg'}),
        'https://a/err.jpg': () async => throw Exception('boom'),
      };
      for (final e in cases.entries) {
        final r = await http.runWithClient(() => store.download(e.key),
            () => MockClient((_) => e.value()));
        expect(r, isNull, reason: e.key);
        expect(await store.localPath(e.key), isNull);
      }
      final root = Directory('${dir.path}/rappel_images');
      if (root.existsSync()) {
        expect(root.listSync(), isEmpty);
      }
    });

    test('downloadAll skips stored and limits concurrency', () async {
      final urls = List.generate(6, (i) => 'https://a/$i.jpg');
      await http.runWithClient(
          () => store.download(urls[0]), () => MockClient((_) async => _img()));
      var calls = 0, inFlight = 0, maxInFlight = 0;
      await http.runWithClient(() => store.downloadAll(urls, concurrency: 2),
          () {
        return MockClient((_) async {
          calls++;
          inFlight++;
          if (inFlight > maxInFlight) maxInFlight = inFlight;
          await Future<void>.delayed(const Duration(milliseconds: 10));
          inFlight--;
          return _img();
        });
      });
      expect(calls, 5);
      expect(maxInFlight, lessThanOrEqualTo(2));
    });

    test('retainOnly deletes the others', () async {
      final urls = ['https://a/1.jpg', 'https://a/2.jpg', 'https://a/3.jpg'];
      await http.runWithClient(() => store.downloadAll(urls),
          () => MockClient((_) async => _img()));
      expect(await store.retainOnly({urls[0]}), 2);
      expect(await store.localPath(urls[0]), isNotNull);
      expect(await store.localPath(urls[1]), isNull);
    });

    test('retainOnly on missing root returns 0', () async {
      expect(await store.retainOnly({}), 0);
    });
  });

  group('OfflineImage', () {
    Widget host(ImageStore s, Widget child) => ProviderScope(
          overrides: [imageStoreProvider.overrideWithValue(s)],
          child: MaterialApp(home: Scaffold(body: SizedBox(
              width: 100, height: 100, child: child))),
        );

    testWidgets('local file branch without network', (tester) async {
      final fake = _FakeStore(local: '/nonexistent/x');
      await tester.pumpWidget(host(fake, const OfflineImage('https://a/1.jpg')));
      await tester.pump();
      expect(fake.downloads, 0);
      expect(find.byType(Image), findsOneWidget);
    });

    testWidgets('downloads when not stored', (tester) async {
      final fake = _FakeStore(downloaded: '/nonexistent/y');
      await tester.pumpWidget(host(fake, const OfflineImage('https://a/1.jpg')));
      await tester.pump();
      await tester.pump();
      expect(fake.downloads, 1);
      expect(find.byType(Image), findsOneWidget);
    });

    testWidgets('failure shows default placeholder', (tester) async {
      await tester.pumpWidget(
          host(_FakeStore(), const OfflineImage('https://a/1.jpg')));
      await tester.pump();
      await tester.pump();
      expect(find.text('Image indisponible'), findsOneWidget);
    });

    testWidgets('failure uses errorBuilder', (tester) async {
      await tester.pumpWidget(host(
          _FakeStore(),
          OfflineImage('https://a/1.jpg',
              errorBuilder: (_) => const Text('custom'))));
      await tester.pump();
      await tester.pump();
      expect(find.text('custom'), findsOneWidget);
    });

    testWidgets('throwing store shows placeholder', (tester) async {
      await tester.pumpWidget(host(
          _FakeStore(throws: true), const OfflineImage('https://a/1.jpg')));
      await tester.pump();
      await tester.pump();
      expect(find.text('Image indisponible'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

class _FakeStore extends ImageStore {
  _FakeStore({this.local, this.downloaded, this.throws = false});
  final String? local;
  final String? downloaded;
  final bool throws;
  int downloads = 0;

  @override
  Future<String?> localPath(String url) async {
    if (throws) throw StateError('no plugin');
    return local;
  }

  @override
  Future<String?> download(String url) async {
    downloads++;
    return downloaded;
  }
}
