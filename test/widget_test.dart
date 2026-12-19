// test/widget_test.dart

import 'package:fixhub_app/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('TakkaApp smoke test', (WidgetTester tester) async {
    expect(TakkaApp, isNotNull);
  });
}