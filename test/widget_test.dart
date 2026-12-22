import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:blindspot/main.dart';
import 'package:blindspot/services/app_data.dart';

void main() {
  testWidgets('Mostra il pulsante PARLA', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final data = await AppData.load();

    await tester.pumpWidget(AccessibleAssistantApp(data: data));

    expect(find.text('PARLA'), findsOneWidget);
  });
}
