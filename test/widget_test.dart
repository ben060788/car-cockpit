import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mazda3_cockpit/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('cockpit dashboard shows Mazda3 chrome', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(1280, 720));
    await tester.pumpWidget(const Mazda3CockpitApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('MAZDA3'), findsOneWidget);
    expect(find.text('儀表'), findsOneWidget);
    expect(find.text('油耗'), findsOneWidget);
    expect(find.text('開啟導航'), findsOneWidget);
    expect(find.text('音樂'), findsWidgets);
    expect(find.textContaining('Brave'), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });
}
