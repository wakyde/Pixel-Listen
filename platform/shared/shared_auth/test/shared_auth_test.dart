import 'package:flutter_test/flutter_test.dart';

import 'package:shared_auth/shared_auth.dart';

void main() {
  test('ApiConfig defaults to local backend', () {
    expect(ApiConfig.defaultBaseUrl, 'http://localhost:8000');
    expect(ApiConfig.currentBaseUrl, ApiConfig.defaultBaseUrl);
  });
}