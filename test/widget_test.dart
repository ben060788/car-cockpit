import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mazda3_cockpit/main.dart';
import 'package:mazda3_cockpit/models/models.dart';
import 'package:mazda3_cockpit/state/cockpit_controller.dart';
import 'package:mazda3_cockpit/theme/cockpit_theme.dart';
import 'package:mazda3_cockpit/ui/cockpit_shell.dart';
import 'package:mazda3_cockpit/ui/instruments.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpAt(WidgetTester tester, Size size) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(const Mazda3CockpitApp());
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _openPage(WidgetTester tester, String label, {required bool short}) async {
  if (short) {
    final target = find.byTooltip(label);
    final nav = find.descendant(
      of: find.byKey(const Key('side-nav')),
      matching: find.byType(Scrollable),
    );
    if (target.evaluate().isEmpty) {
      try {
        await tester.scrollUntilVisible(target, 48, scrollable: nav);
      } on StateError {
        await tester.scrollUntilVisible(target, -48, scrollable: nav);
      }
    }
    await tester.ensureVisible(target);
    await tester.pump();
    await tester.tap(target);
  } else {
    await tester.tap(find.text(label));
  }
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 200));
  expect(tester.takeException(), isNull);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('phone landscape dashboard keeps map and music usable', (tester) async {
    await _pumpAt(tester, const Size(780, 360));

    expect(find.text('MAZDA3'), findsOneWidget);
    await tester.tap(find.text('MAZDA3'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'CX-5');
    await tester.tap(find.text('儲存'));
    await tester.pump();
    expect(find.text('CX-5'), findsOneWidget);
    expect(find.byTooltip('儀表'), findsOneWidget);
    expect(find.byTooltip('開啟導航'), findsOneWidget);
    expect(find.byTooltip('回到目前位置'), findsOneWidget);
    expect(find.text('夜間'), findsOneWidget);
    expect(find.text('時速'), findsOneWidget);
    expect(find.byType(FlutterMap), findsOneWidget);
    expect(find.byIcon(Icons.play_circle), findsOneWidget);
    expect(find.byIcon(Icons.skip_next), findsOneWidget);
    expect(find.byIcon(Icons.skip_previous), findsOneWidget);
    expect(find.textContaining('Brave'), findsWidgets);
    expect(find.text('天氣'), findsOneWidget);
    expect(find.byType(AltitudeReadout), findsOneWidget);
    expect(find.text('高度'), findsOneWidget);
    expect(find.text('無高度資料'), findsOneWidget);
    expect(tester.takeException(), isNull);

    for (final label in ['導航', '音樂', '影片', '油耗', '藍牙', '設定', '儀表']) {
      await _openPage(tester, label, short: true);
      if (label == '設定') {
        expect(find.text('更新來源'), findsOneWidget);
        expect(find.textContaining('GitHub'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('自訂速限'),
          80,
          scrollable: find.descendant(
            of: find.byKey(const Key('settings-list')),
            matching: find.byType(Scrollable),
          ),
        );
        expect(find.text('時速顯示'), findsOneWidget);
        expect(find.text('自訂速限'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('記住車位'),
          80,
          scrollable: find.descendant(
            of: find.byKey(const Key('settings-list')),
            matching: find.byType(Scrollable),
          ),
        );
        expect(find.text('記住車位'), findsOneWidget);
      }
    }

    await tester.tap(find.text('夜間'));
    await tester.pump();
    expect(find.text('夜間模式'), findsOneWidget);
    expect(find.text('離開夜間'), findsOneWidget);
    await tester.tap(find.text('離開夜間'));
    await tester.pump();
    expect(find.text('夜間'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('short landscape dashboard shows GPS altitude in meters', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(780, 360);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = CockpitController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildCockpitTheme(),
        home: CockpitShell(controller: controller),
      ),
    );
    await tester.pump();
    controller.gps = GpsFix(
      latitude: 25.0330,
      longitude: 121.5654,
      timestamp: DateTime.utc(2026, 12, 28, 10),
      speedMps: 0,
      altitudeM: 18,
      accuracyM: 5,
    );
    controller.notifyListeners();
    await tester.pump();

    expect(find.byType(AltitudeReadout), findsOneWidget);
    expect(
      find.descendant(of: find.byType(AltitudeReadout), matching: find.text('高度')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byType(AltitudeReadout), matching: find.text('18')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byType(AltitudeReadout), matching: find.text('公尺')),
      findsOneWidget,
    );
    expect(find.text('無高度資料'), findsNothing);
    expect(find.byType(FlutterMap), findsOneWidget);
    expect(find.text('天氣'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('car head-unit dashboard keeps map and music usable', (tester) async {
    await _pumpAt(tester, const Size(1024, 600));

    expect(find.text('MAZDA3'), findsOneWidget);
    expect(find.text('儀表'), findsOneWidget);
    expect(find.text('開啟導航'), findsOneWidget);
    expect(find.text('夜間'), findsOneWidget);
    expect(find.byType(FlutterMap), findsOneWidget);
    expect(find.byIcon(Icons.play_circle), findsOneWidget);
    expect(find.textContaining('Brave'), findsWidgets);
    expect(find.text('天氣'), findsOneWidget);
    expect(find.byType(AltitudeTape), findsOneWidget);
    expect(find.bySemanticsLabel('無高度資料'), findsOneWidget);
    expect(tester.takeException(), isNull);

    for (final label in ['導航', '音樂', '影片', '油耗', '藍牙', '設定', '儀表']) {
      await _openPage(tester, label, short: false);
      if (label == '設定') {
        expect(find.text('更新來源'), findsOneWidget);
        expect(find.textContaining('GitHub'), findsOneWidget);
      }
    }

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('taller head-unit dashboard keeps map, music, and altitude', (tester) async {
    await _pumpAt(tester, const Size(1280, 480));

    expect(find.text('MAZDA3'), findsOneWidget);
    expect(find.byType(FlutterMap), findsOneWidget);
    expect(find.byIcon(Icons.play_circle), findsOneWidget);
    expect(find.text('天氣'), findsOneWidget);
    expect(find.byType(AltitudeTape), findsOneWidget);
    expect(find.text('夜間'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });
}
