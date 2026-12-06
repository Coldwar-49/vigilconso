import 'package:flutter_test/flutter_test.dart';
import 'package:vigiconso/utils/image_utils.dart';

void main() {
  group('ImageUtils.extractImageUrls', () {
    test('splits on pipe', () {
      expect(ImageUtils.extractImageUrls('https://a/1.jpg|https://a/2.jpg'),
          ['https://a/1.jpg', 'https://a/2.jpg']);
    });
    test('strips quotes and drops junk', () {
      expect(ImageUtils.extractImageUrls('"https://a/1.jpg", junk'),
          ['https://a/1.jpg']);
    });
    test('handles lists and removes duplicates', () {
      expect(ImageUtils.extractImageUrls(['https://a/1.jpg', 3, 'https://a/1.jpg']),
          ['https://a/1.jpg']);
    });
    test('null and empty', () {
      expect(ImageUtils.extractImageUrls(null), isEmpty);
      expect(ImageUtils.firstImageUrl(''), isNull);
      expect(ImageUtils.firstImageUrl('https://a/1.jpg;https://a/2.jpg'),
          'https://a/1.jpg');
    });
  });

  group('ImageUtils.proxiedUrl', () {
    test('returns wsrv.nl URL for a standard URL', () {
      const input = 'http://example.com/img.jpg';
      final result = ImageUtils.proxiedUrl(input);
      expect(result, startsWith('https://wsrv.nl/?url='));
      expect(result, contains('&output=jpg&q=85'));
    });

    test('encodes special characters in URL', () {
      const input = 'http://example.com/img with spaces.jpg';
      final result = ImageUtils.proxiedUrl(input);
      expect(result, isNot(contains(' ')));
    });

    test('result contains encoded source URL', () {
      const input = 'https://source.example.com/photo.png';
      final result = ImageUtils.proxiedUrl(input);
      expect(result, contains(Uri.encodeComponent(input)));
    });
  });
}
