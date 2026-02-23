import 'package:flutter_test/flutter_test.dart';
import 'package:farmpro_mobile/src/core/auth/permissions.dart';

void main() {
  test('worker has production create access', () {
    expect(hasActionAccess('worker', 'production.create'), isTrue);
    expect(hasActionAccess('worker', 'users.manage'), isFalse);
  });

  test('veterinarian route access is restricted', () {
    expect(hasRouteAccess('veterinarian', 'health'), isTrue);
    expect(hasRouteAccess('veterinarian', 'sales'), isFalse);
  });
}
