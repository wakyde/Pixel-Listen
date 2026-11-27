import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shared_ui/shared_ui.dart';

void main() {
  test('platform palette keeps brand colors', () {
    expect(PlatformColors.primary, const Color(0xFF3B82F6));
    expect(PlatformColors.error, const Color(0xFFEF4444));
  });
}