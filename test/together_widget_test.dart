import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:little_us/store.dart';
import 'package:little_us/fridge_widget.dart';
import 'package:little_us/together/together_screen.dart';

class _NoFridge implements FridgeBridge {
  @override bool get supported => false;
  @override Future<void> update(Map<String, Object?> snapshot) async {}
  @override Future<bool> requestPin() async => false;
}

void main() {
  testWidgets('fund screen opens on demo home without external services', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = AppStore(await SharedPreferences.getInstance(),
      fridgeBridge: _NoFridge());
    await store.startDemo();
    await tester.pumpWidget(MaterialApp(home: OurTogetherFundScreen(store: store)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Our Together Fund'), findsOneWidget);
    expect(find.text('Projects'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });
}
