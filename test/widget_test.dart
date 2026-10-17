import 'package:flutter_test/flutter_test.dart';

import 'package:fearless_falcons/main.dart';

void main() {
  testWidgets('app loads the club dashboard', (tester) async {
    await tester.pumpWidget(const FearlessFalconsApp());
    await tester.pumpAndSettle();

    expect(find.text('FEARLESS FALCONS'), findsOneWidget);
    expect(find.text('The season so far'), findsOneWidget);
    expect(find.text('RIVERSIDE\nRANGERS'), findsOneWidget);
  });
}
