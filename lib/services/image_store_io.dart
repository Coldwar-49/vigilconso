import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../utils/image_utils.dart';

/// Stockage epingle des images de rappels dans le dossier de support de
/// l'application (pas le cache, que l'OS peut purger).
class ImageStore {
  ImageStore({Future<String> Function()? rootPath}) : _rootPath = rootPath;

  static const int maxBytes = 5 * 1024 * 1024;

  final Future<String> Function()? _rootPath;
  final Map<String, Future<String?>> _inFlight = {};

  Future<String> _root() async {
    final custom = _rootPath;
    if (custom != null) return custom();
    final dir = await getApplicationSupportDirectory();
    return '${dir.path}/rappel_images';
  }

  static String _name(String url) =>
      sha1.convert(utf8.encode(url)).toString();

  Future<String?> localPath(String url) async {
    try {
      final file = File('${await _root()}/${_name(url)}');
      return await file.exists() ? file.path : null;
    } catch (_) {
      return null;
    }
  }

  Future<String?> download(String url) {
    return _inFlight.putIfAbsent(url, () async {
      try {
        return await _download(url);
      } catch (_) {
        return null;
      } finally {
        _inFlight.remove(url);
      }
    });
  }

  Future<String?> _download(String url) async {
    final existing = await localPath(url);
    if (existing != null) return existing;

    final response = await http
        .get(Uri.parse(ImageUtils.proxiedUrl(url)))
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) return null;
    final type = response.headers['content-type'] ?? '';
    if (!type.startsWith('image/')) return null;
    if (response.bodyBytes.length > maxBytes) return null;

    final dir = Directory(await _root());
    await dir.create(recursive: true);
    final target = '${dir.path}/${_name(url)}';
    final tmp = File('$target.tmp');
    try {
      await tmp.writeAsBytes(response.bodyBytes, flush: true);
      await tmp.rename(target);
    } catch (_) {
      if (await tmp.exists()) await tmp.delete();
      return null;
    }
    return target;
  }

  Future<void> downloadAll(Iterable<String> urls, {int concurrency = 4}) async {
    final pending = <String>[];
    for (final url in urls.toSet()) {
      if (await localPath(url) == null) pending.add(url);
    }
    var index = 0;
    Future<void> worker() async {
      while (index < pending.length) {
        final url = pending[index++];
        await download(url);
      }
    }

    final count = concurrency < 1 ? 1 : concurrency;
    await Future.wait(List.generate(count, (_) => worker()));
  }

  Future<int> retainOnly(Set<String> keepUrls) async {
    try {
      final dir = Directory(await _root());
      if (!await dir.exists()) return 0;
      final keep = keepUrls.map(_name).toSet();
      var deleted = 0;
      await for (final entity in dir.list()) {
        if (entity is! File) continue;
        final base = entity.uri.pathSegments.last;
        if (keep.contains(base)) continue;
        try {
          await entity.delete();
          deleted++;
        } catch (_) {}
      }
      return deleted;
    } catch (_) {
      return 0;
    }
  }
}
