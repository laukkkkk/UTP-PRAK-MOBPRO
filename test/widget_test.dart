import 'package:flutter_test/flutter_test.dart';

import 'package:ingatin/app.dart';

void main() {
  testWidgets('Ingatin placeholder smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const IngatinApp());

    expect(find.text('Ingatin'), findsAtLeastNWidgets(1));
  });
}
