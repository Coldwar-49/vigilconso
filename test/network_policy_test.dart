import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigiconso/utils/network_policy.dart';

void main() {
  test('allowsImagePrefetch', () {
    expect(allowsImagePrefetch([ConnectivityResult.wifi]), true);
    expect(allowsImagePrefetch([ConnectivityResult.ethernet]), true);
    expect(allowsImagePrefetch([ConnectivityResult.mobile]), false);
    expect(allowsImagePrefetch([ConnectivityResult.wifi, ConnectivityResult.mobile]), false);
    expect(allowsImagePrefetch([ConnectivityResult.none]), false);
    expect(allowsImagePrefetch([]), false);
  });

  test('isDisconnected', () {
    expect(isDisconnected([]), true);
    expect(isDisconnected([ConnectivityResult.none]), true);
    expect(isDisconnected([ConnectivityResult.wifi]), false);
  });
}
