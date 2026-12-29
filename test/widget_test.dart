import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mazda3_cockpit/main.dart';
import 'package:mazda3_cockpit/models/models.dart';
import 'package:mazda3_cockpit/state/cockpit_controller.dart';
import 'package:mazda3_cockpit/theme/cockpit_theme.dart';
import 'package:mazda3_cockpit/ui/cockpit_shell.dart';
import 'package:mazda3_cockpit/ui/home_side_panel.dart';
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

Future<void> _openPage(
  WidgetTester tester,
  String label, {
  required bool short,
}) async {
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

  testWidgets('phone landscape dashboard keeps map and music usable', (
    tester,
  ) async {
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

  testWidgets('short landscape dashboard shows GPS altitude in meters', (
    tester,
  ) async {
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
      find.descendant(
        of: find.byType(AltitudeReadout),
        matching: find.text('高度'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(AltitudeReadout),
        matching: find.text('18'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(AltitudeReadout),
        matching: find.text('公尺'),
      ),
      findsOneWidget,
    );
    expect(find.text('無高度資料'), findsNothing);
    expect(find.byType(FlutterMap), findsOneWidget);
    expect(find.text('天氣'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('short landscape weather and home widgets stay fully visible', (
    tester,
  ) async {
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
    controller.weather = WeatherSnapshot(
      placeName: '台北',
      temperatureC: 16,
      humidityPercent: 97,
      windKmh: 5,
      weatherCode: 51,
      rainProbabilityPercent: 40,
      observedAt: DateTime.utc(2026, 12, 29, 1),
      daily: const [],
      fromGps: false,
    );
    controller.weatherStatus = '使用手動城市：台北';
    controller.notifyListeners();
    await tester.pump();

    expect(find.text('無高度資料'), findsOneWidget);
    final altitudeText = tester.renderObject<RenderBox>(find.text('無高度資料'));
    expect(altitudeText.size.height, lessThan(20));

    final weatherPanel = find.byType(HomeSidePanel);
    expect(
      find.descendant(of: weatherPanel, matching: find.text('16°C')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: weatherPanel, matching: find.text('濕度')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: weatherPanel, matching: find.text('降雨')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: weatherPanel, matching: find.text('40%')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: weatherPanel, matching: find.text('風速')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: weatherPanel, matching: find.text('5 km/h')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: weatherPanel, matching: find.text('設定城市')),
      findsOneWidget,
    );

    final rain = tester.getRect(find.text('降雨'));
    final wind = tester.getRect(find.text('風速'));
    final city = tester.getRect(find.text('設定城市'));
    expect(rain.bottom, lessThanOrEqualTo(city.top));
    expect(wind.bottom, lessThanOrEqualTo(city.top));
    expect(rain.height, greaterThan(10));
    expect(wind.height, greaterThan(10));
    expect(tester.takeException(), isNull);

    for (final title in ['羅盤', '姿態', '行程', '車位', '天氣']) {
      await tester.tap(find.text('點此切換'));
      await tester.pump();
      expect(find.text(title), findsOneWidget);
      expect(tester.takeException(), isNull);
      if (title == '行程') {
        expect(find.text('重設行程'), findsOneWidget);
        final reset = tester.getRect(find.text('重設行程'));
        final average = tester.getRect(find.textContaining('平均'));
        expect(average.bottom, lessThanOrEqualTo(reset.top));
      }
      if (title == '車位') {
        expect(find.text('記住車位'), findsOneWidget);
        expect(find.text('導航'), findsOneWidget);
        expect(find.text('地圖'), findsOneWidget);
      }
    }

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('car head-unit dashboard keeps map and music usable', (
    tester,
  ) async {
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

  testWidgets('taller head-unit dashboard keeps map, music, and altitude', (
    tester,
  ) async {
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

  testWidgets('head-unit weather rows stay above the city button', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final size in [const Size(1280, 480), const Size(1024, 600)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      final controller = CockpitController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildCockpitTheme(),
          home: CockpitShell(controller: controller),
        ),
      );
      await tester.pump();
      controller.weather = WeatherSnapshot(
        placeName: '台北',
        temperatureC: 16,
        humidityPercent: 97,
        windKmh: 5,
        weatherCode: 51,
        rainProbabilityPercent: 40,
        observedAt: DateTime.utc(2026, 12, 29, 1),
        daily: [
          DailyForecast(
            date: DateTime.utc(2026, 12, 29),
            weatherCode: 51,
            minC: 16,
            maxC: 22,
            rainProbabilityPercent: 81,
          ),
        ],
        fromGps: false,
      );
      controller.weatherStatus = '使用手動城市：台北';
      controller.notifyListeners();
      await tester.pump();

      final weatherPanel = find.byType(HomeSidePanel);
      expect(
        find.descendant(of: weatherPanel, matching: find.text('降雨')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: weatherPanel, matching: find.text('40%')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: weatherPanel, matching: find.text('風速')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: weatherPanel, matching: find.text('手動設定城市')),
        findsOneWidget,
      );

      final rain = tester.getRect(
        find.descendant(of: weatherPanel, matching: find.text('降雨')),
      );
      final wind = tester.getRect(
        find.descendant(of: weatherPanel, matching: find.text('風速')),
      );
      final city = tester.getRect(find.text('手動設定城市'));
      expect(rain.bottom, lessThanOrEqualTo(city.top));
      expect(wind.bottom, lessThanOrEqualTo(city.top));
      if (size.height >= 560) {
        expect(
          find.descendant(of: weatherPanel, matching: find.text('預報')),
          findsOneWidget,
        );
        final forecast = tester.getRect(
          find.descendant(of: weatherPanel, matching: find.text('預報')),
        );
        expect(forecast.bottom, lessThanOrEqualTo(city.top));
      }
      expect(tester.takeException(), isNull);

      for (final title in ['羅盤', '姿態', '行程', '車位', '天氣']) {
        await tester.tap(find.text('點此切換'));
        await tester.pump();
        expect(find.text(title), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    }
  });
}
