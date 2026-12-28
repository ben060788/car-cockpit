import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/weather_codes.dart';
import '../state/cockpit_controller.dart';
import '../theme/cockpit_theme.dart';
import 'layout_metrics.dart';

class WeatherPanel extends StatelessWidget {
  const WeatherPanel({super.key, required this.controller, this.embedded = false});

  final CockpitController controller;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final weather = controller.weather;
    final child = weather == null
        ? _EmptyWeather(controller: controller, embedded: embedded)
        : _WeatherBody(controller: controller, weather: weather, embedded: embedded);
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
          const Text('天氣', style: TextStyle(color: CockpitColors.cyan, fontSize: 16)),
        const SizedBox(height: 8),
        Expanded(
          child: Text(
            controller.weatherLoading ? '正在取得天氣…' : controller.weatherStatus,
            style: const TextStyle(color: CockpitColors.muted, fontSize: 14),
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
    final short = CockpitLayout.of(context).short;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (!embedded)
              const Text('天氣', style: TextStyle(color: CockpitColors.cyan, fontSize: 16)),
            const Spacer(),
            Flexible(
              child: Text(
                weather.placeName,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: CockpitColors.muted, fontSize: 12),
              ),
            ),
          ],
        ),
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    weatherGlyph(weather.weatherCode),
                    style: TextStyle(fontSize: short ? 22 : 34),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${weather.temperatureC.round()}°C',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: short ? 26 : 40,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              Text(
                weatherLabel(weather.weatherCode),
                style: TextStyle(color: CockpitColors.text, fontSize: short ? 14 : 18),
              ),
              const SizedBox(height: 6),
              _Metric(label: '濕度', value: '${weather.humidityPercent}%'),
              _Metric(
                label: '降雨',
                value: weather.rainProbabilityPercent == null
                    ? '無資料'
                    : '${weather.rainProbabilityPercent}%',
              ),
              _Metric(label: '風速', value: '${weather.windKmh.toStringAsFixed(0)} km/h'),
              if (!short) ...[
                const SizedBox(height: 6),
                const Text('預報', style: TextStyle(color: CockpitColors.cyan, fontSize: 14)),
                const SizedBox(height: 4),
                ...weather.daily.take(3).map((day) {
                  final rain = day.rainProbabilityPercent == null
                      ? ''
                      : '  雨 ${day.rainProbabilityPercent}%';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '${day.date.month}/${day.date.day}  ${weatherLabel(day.weatherCode)}  ${day.minC.round()}~${day.maxC.round()}°$rain',
                      style: const TextStyle(color: CockpitColors.text, fontSize: 13),
                    ),
                  );
                }),
              ],
              Text(
                controller.weatherStatus,
                style: const TextStyle(color: CockpitColors.muted, fontSize: 11),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        _CityButton(controller: controller),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          SizedBox(
            width: 72,
            child: Text(label, style: const TextStyle(color: CockpitColors.muted)),
          ),
          Text(value, style: const TextStyle(color: CockpitColors.text, fontSize: 16)),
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
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton(
        onPressed: () => _askCity(context),
        child: Text(
          CockpitLayout.of(context).short ? '設定城市' : '手動設定城市',
          style: const TextStyle(fontSize: 13),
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
          title: const Text('輸入城市'),
          content: TextField(
            controller: textController,
            autofocus: true,
            decoration: const InputDecoration(hintText: '例如：台北、高雄、台中'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
            TextButton(
              onPressed: () => Navigator.pop(context, textController.text),
              child: const Text('更新'),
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
