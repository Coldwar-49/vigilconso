/// Stub web : pas de stockage de fichiers, les images passent par le reseau.
class ImageStore {
  ImageStore({Future<String> Function()? rootPath});

  static const int maxBytes = 5 * 1024 * 1024;

  Future<String?> localPath(String url) async => null;

  Future<String?> download(String url) async => null;

  Future<void> downloadAll(Iterable<String> urls, {int concurrency = 4}) async {}

  Future<int> retainOnly(Set<String> keepUrls) async => 0;
}
