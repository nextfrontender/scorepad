import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fearless_falcons/club_theme.dart';
import 'package:fearless_falcons/core/app_appearance.dart';
import 'package:fearless_falcons/screens/settings_screen.dart';

void main() {
  testWidgets('settings displays the supplied app icon artwork', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildClubTheme(),
        home: AppSettingsScreen(
          appearance: const AppAppearance(),
          onAppearanceChanged: (_) async {},
        ),
      ),
    );

    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('settings-app-icon-preview')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
