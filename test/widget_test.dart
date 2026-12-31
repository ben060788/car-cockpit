import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mazda3_cockpit/fuel/fuel_charts.dart';
import 'package:mazda3_cockpit/main.dart';
import 'package:mazda3_cockpit/models/models.dart';
import 'package:mazda3_cockpit/nav/nav_guidance.dart';
import 'package:mazda3_cockpit/state/cockpit_controller.dart';
import 'package:mazda3_cockpit/theme/cockpit_theme.dart';
import 'package:mazda3_cockpit/theme/day_night.dart';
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
    expect(find.byKey(const Key('night-mode-button')), findsOneWidget);
    expect(find.byKey(const Key('status-clock')), findsOneWidget);
    expect(find.textContaining('週'), findsWidgets);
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
      expect(tester.takeException(), isNull, reason: 'overflow on $label');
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

    await tester.tap(find.byKey(const Key('night-mode-button')));
    await tester.pump();
    expect(find.text('夜間模式'), findsOneWidget);
    expect(find.text('離開夜間'), findsOneWidget);
    await tester.tap(find.text('離開夜間'));
    await tester.pump();
    expect(find.byKey(const Key('night-mode-button')), findsOneWidget);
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
    expect(city.bottom, lessThanOrEqualTo(tester.getRect(weatherPanel).bottom));
    expect(tester.takeException(), isNull);

    controller.navGuidance = sampleScreenshotGuidance();
    controller.banner = '已記住車位';
    controller.notifyListeners();
    await tester.pump();
    final guidedCity = tester.getRect(find.text('設定城市'));
    final guidedPanel = tester.getRect(find.byType(HomeSidePanel));
    expect(find.text('降雨'), findsOneWidget);
    expect(find.text('風速'), findsOneWidget);
    expect(guidedCity.bottom, lessThanOrEqualTo(guidedPanel.bottom + 0.5));
    expect(guidedCity.top, greaterThan(tester.getRect(find.text('風速')).bottom));
    expect(tester.takeException(), isNull);
    controller.banner = null;
    controller.navGuidance = NavGuidance.idle(permissionGranted: false);
    controller.notifyListeners();
    await tester.pump();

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
    expect(find.byKey(const Key('night-mode-button')), findsOneWidget);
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
    expect(find.byKey(const Key('night-mode-button')), findsOneWidget);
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

  testWidgets('requested head-unit sizes stay intact in light and dark', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final size in const [
      Size(1024, 600),
      Size(800, 480),
      Size(1280, 720),
      Size(780, 360),
    ]) {
      for (final light in [true, false]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        final controller = CockpitController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          MaterialApp(
            theme: buildCockpitTheme(light: light),
            home: CockpitShell(controller: controller),
          ),
        );
        await tester.pump();
        controller.themePreference = light
            ? ThemePreference.light
            : ThemePreference.dark;
        controller.fuelFills = sampleScreenshotFills();
        controller.navGuidance = sampleScreenshotGuidance();
        controller.banner = '已記住車位';
        controller.notifyListeners();
        await tester.pump();
        expect(tester.takeException(), isNull);

        final nav = tester.getRect(find.byKey(const Key('side-nav')));
        expect(nav.top, greaterThanOrEqualTo(0));
        expect(nav.bottom, lessThanOrEqualTo(size.height + 0.5));
        if (size.height < 430) {
          final cityButton = tester.getRect(find.text('設定城市'));
          final weatherPanel = tester.getRect(find.byType(HomeSidePanel));
          expect(cityButton.bottom, lessThanOrEqualTo(weatherPanel.bottom + 0.5));
        }

        if (size.height >= 560) {
          await tester.tap(find.text('導航').first);
        } else {
          await tester.tap(find.byTooltip('導航'));
        }
        await tester.pump();
        expect(find.textContaining('右轉'), findsWidgets);
        expect(find.textContaining('緯度'), findsNothing);
        expect(tester.takeException(), isNull);

        if (size.height >= 560) {
          await tester.tap(find.text('影片'));
        } else {
          await tester.tap(find.byTooltip('影片'));
        }
        await tester.pump();
        expect(find.byKey(const Key('receiver-pin')), findsOneWidget);
        expect(find.byKey(const Key('video-page-scrollbar')), findsOneWidget);
        expect(find.text('顯示網址'), findsOneWidget);
        expect(tester.takeException(), isNull);

        if (size.height >= 560) {
          await tester.tap(find.text('油耗'));
        } else {
          await tester.tap(find.byTooltip('油耗'));
        }
        await tester.pump();
        expect(find.text('油耗趨勢'), findsOneWidget);
        expect(find.textContaining('尚無完整加油'), findsNothing);
        expect(tester.takeException(), isNull);

        controller.fuelFills = [];
        controller.notifyListeners();
        await tester.pump();
        expect(find.text('還沒有加油紀錄'), findsOneWidget);
        expect(find.text('尚無完整區間'), findsOneWidget);
        expect(find.text('記錄第一次加油'), findsOneWidget);
        final emptyTitle = tester.getRect(find.text('還沒有加油紀錄'));
        expect(emptyTitle.bottom, lessThanOrEqualTo(size.height));
        expect(tester.takeException(), isNull);
        controller.fuelFills = sampleScreenshotFills();
        controller.notifyListeners();
        await tester.pump();

        controller.sidebarSide = SidebarSide.right;
        controller.notifyListeners();
        await tester.pump();
        final moved = tester.getRect(find.byKey(const Key('side-nav')));
        expect(moved.right, greaterThan(size.width - 20));
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 200));
      }
    }
  });

  testWidgets('status bar says 日間 in light mode and 夜間 in dark mode', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1024, 600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = CockpitController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildCockpitTheme(light: true),
        home: CockpitShell(controller: controller),
      ),
    );
    controller.themePreference = ThemePreference.light;
    controller.notifyListeners();
    await tester.pump();
    expect(find.text('日間'), findsOneWidget);
    expect(find.text('夜間'), findsNothing);

    controller.themePreference = ThemePreference.dark;
    controller.notifyListeners();
    await tester.pump();
    expect(find.text('夜間'), findsOneWidget);
    expect(find.text('日間'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('video page shows a QR code and can reveal the receiver URL', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1024, 600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = CockpitController();
    addTearDown(controller.dispose);
    controller.pin = '246810';
    controller.receiverUrls = [
      'http://8.8.8.8:8787',
      'http://192.168.1.20:8787',
    ];
    controller.page = CockpitPage.video;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildCockpitTheme(light: true),
        home: CockpitShell(controller: controller),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('receiver-qr')), findsOneWidget);
    expect(find.text('PIN：246810'), findsOneWidget);
    expect(find.text('http://192.168.1.20:8787'), findsNothing);
    expect(find.text('區網 1'), findsOneWidget);
    await tester.tap(find.byKey(const Key('toggle-receiver-url')));
    await tester.pump();
    expect(find.text('http://192.168.1.20:8787'), findsOneWidget);
    await tester.tap(find.byKey(const Key('receiver-url-1')));
    await tester.pump();
    expect(find.text('http://8.8.8.8:8787'), findsOneWidget);
    expect(find.byKey(const Key('video-page-scroll')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });
}
