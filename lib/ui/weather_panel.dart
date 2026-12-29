import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/weather_codes.dart';
import '../state/cockpit_controller.dart';
import '../theme/cockpit_theme.dart';
import 'layout_metrics.dart';

class WeatherPanel extends StatelessWidget {
  const WeatherPanel({
    super.key,
    required this.controller,
    this.embedded = false,
  });

  final CockpitController controller;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final weather = controller.weather;
    final child = weather == null
        ? _EmptyWeather(controller: controller, embedded: embedded)
        : _WeatherBody(
            controller: controller,
            weather: weather,
            embedded: embedded,
          );
    if (embedded) {
      return child;
    }
    return Container(
      decoration: cockpitPanelDecoration(),
      padding: EdgeInsets.all(CockpitLayout.of(context).short ? 8 : 12),
      child: child,
    );
  }
}

class _EmptyWeather extends StatelessWidget {
  const _EmptyWeather({required this.controller, required this.embedded});

  final CockpitController controller;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!embedded)
          Text(
            '天氣',
            style: TextStyle(color: CockpitColors.cyan, fontSize: 16),
          ),
        const SizedBox(height: 8),
        Expanded(
          child: Text(
            controller.weatherLoading ? '正在取得天氣…' : controller.weatherStatus,
            style: TextStyle(color: CockpitColors.muted, fontSize: 14),
          ),
        ),
        _CityButton(controller: controller),
      ],
    );
  }
}

class _WeatherBody extends StatelessWidget {
  const _WeatherBody({
    required this.controller,
    required this.weather,
    required this.embedded,
  });

  final CockpitController controller;
  final WeatherSnapshot weather;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final layout = CockpitLayout.of(context);
    if (layout.short) {
      return _ShortWeatherBody(controller: controller, weather: weather);
    }
    final dense = layout.size.height < 560;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (!embedded)
              Text(
                '天氣',
                style: TextStyle(color: CockpitColors.cyan, fontSize: 16),
              ),
            const Spacer(),
            Flexible(
              child: Text(
                weather.placeName,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: CockpitColors.muted,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
        Expanded(
          child: dense
              ? _DenseWeatherDetails(controller: controller, weather: weather)
              : ListView(
                  padding: EdgeInsets.zero,
                  children: _weatherDetails(
                    controller: controller,
                    weather: weather,
                    dense: false,
                    showForecast: true,
                  ),
                ),
        ),
        const SizedBox(height: 4),
        _CityButton(controller: controller),
      ],
    );
  }
}

class _ShortWeatherBody extends StatelessWidget {
  const _ShortWeatherBody({required this.controller, required this.weather});

  final CockpitController controller;
  final WeatherSnapshot weather;

  @override
  Widget build(BuildContext context) {
    final rain = weather.rainProbabilityPercent == null
        ? '無資料'
        : '${weather.rainProbabilityPercent}%';
    return LayoutBuilder(
      builder: (context, constraints) {
        final tight = constraints.maxHeight < 150;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  '${weather.temperatureC.round()}°C',
                  style: TextStyle(
                    color: CockpitColors.text,
                    fontSize: tight ? 18 : 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    weatherLabel(weather.weatherCode),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: CockpitColors.text,
                      fontSize: tight ? 12 : 13,
                    ),
                  ),
                ),
              ],
            ),
            if (!tight)
              Text(
                weather.placeName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: CockpitColors.muted, fontSize: 11),
              ),
            SizedBox(height: tight ? 2 : 4),
            _Metric(
              label: '濕度',
              value: '${weather.humidityPercent}%',
              compact: true,
            ),
            _Metric(label: '降雨', value: rain, compact: true),
            _Metric(
              label: '風速',
              value: '${weather.windKmh.toStringAsFixed(0)} km/h',
              compact: true,
            ),
            const Spacer(),
            _CityButton(controller: controller),
          ],
        );
      },
    );
  }
}

class _DenseWeatherDetails extends StatelessWidget {
  const _DenseWeatherDetails({required this.controller, required this.weather});

  final CockpitController controller;
  final WeatherSnapshot weather;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final showForecast =
            constraints.maxHeight >= 250 && weather.daily.isNotEmpty;
        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: _weatherDetails(
              controller: controller,
              weather: weather,
              dense: true,
              showForecast: showForecast,
            ),
          ),
        );
      },
    );
  }
}

List<Widget> _weatherDetails({
  required CockpitController controller,
  required WeatherSnapshot weather,
  required bool dense,
  required bool showForecast,
}) {
  final rain = weather.rainProbabilityPercent == null
      ? '無資料'
      : '${weather.rainProbabilityPercent}%';
  return [
    Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          weatherGlyph(weather.weatherCode),
          style: TextStyle(fontSize: dense ? 26 : 34),
        ),
        const SizedBox(width: 6),
        Text(
          '${weather.temperatureC.round()}°C',
          style: TextStyle(
            color: CockpitColors.text,
            fontSize: dense ? 28 : 40,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
    Text(
      weatherLabel(weather.weatherCode),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(color: CockpitColors.text, fontSize: dense ? 14 : 18),
    ),
    SizedBox(height: dense ? 4 : 6),
    _Metric(label: '濕度', value: '${weather.humidityPercent}%', compact: dense),
    _Metric(label: '降雨', value: rain, compact: dense),
    _Metric(
      label: '風速',
      value: '${weather.windKmh.toStringAsFixed(0)} km/h',
      compact: dense,
    ),
    if (showForecast) ...[
      SizedBox(height: dense ? 4 : 6),
      Text(
        '預報',
        style: TextStyle(color: CockpitColors.cyan, fontSize: dense ? 12 : 14),
      ),
      const SizedBox(height: 4),
      ...weather.daily.take(dense ? 2 : 3).map((day) {
        final rainText = day.rainProbabilityPercent == null
            ? ''
            : '  雨 ${day.rainProbabilityPercent}%';
        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            '${day.date.month}/${day.date.day}  ${weatherLabel(day.weatherCode)}  ${day.minC.round()}~${day.maxC.round()}°$rainText',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: CockpitColors.text,
              fontSize: dense ? 12 : 13,
            ),
          ),
        );
      }),
    ],
    Text(
      controller.weatherStatus,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(color: CockpitColors.muted, fontSize: 11),
    ),
  ];
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    this.compact = false,
  });

  final String label;
  final String value;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: compact ? 2 : 4),
      child: Row(
        children: [
          SizedBox(
            width: compact ? 36 : 72,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: CockpitColors.muted,
                fontSize: compact ? 12 : 14,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: CockpitColors.text,
                fontSize: compact ? 13 : 16,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CityButton extends StatelessWidget {
  const _CityButton({required this.controller});

  final CockpitController controller;

  @override
  Widget build(BuildContext context) {
    final short = CockpitLayout.of(context).short;
    return SizedBox(
      width: double.infinity,
      height: short ? 32 : 48,
      child: OutlinedButton(
        style: short
            ? OutlinedButton.styleFrom(
                minimumSize: const Size(48, 32),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              )
            : null,
        onPressed: () => _askCity(context),
        child: Text(
          short ? '設定城市' : '手動設定城市',
          style: TextStyle(fontSize: 13),
        ),
      ),
    );
  }

  Future<void> _askCity(BuildContext context) async {
    final textController = TextEditingController(text: controller.manualCity);
    final result = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: CockpitColors.panel,
          title: Text('輸入城市'),
          content: TextField(
            controller: textController,
            autofocus: true,
            decoration: InputDecoration(hintText: '例如：台北、高雄、台中'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, textController.text),
              child: Text('更新'),
            ),
          ],
        );
      },
    );
    if (result != null && result.trim().isNotEmpty) {
      await controller.setManualCity(result);
    }
  }
}
