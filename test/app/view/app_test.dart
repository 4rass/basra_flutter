// Ignore for testing purposes
// ignore_for_file: prefer_const_constructors

import 'package:basra_flutter/app/app.dart';
import 'package:basra_flutter/game/game.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('App', () {
    testWidgets('renders BasraGamePage', (tester) async {
      await tester.pumpWidget(App());
      expect(find.byType(BasraGamePage), findsOneWidget);
    });
  });
}
