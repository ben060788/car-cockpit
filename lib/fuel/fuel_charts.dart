import '../models/models.dart';
import 'fuel_calculator.dart';

class ChartPoint {
  const ChartPoint({required this.label, required this.value});

  final String label;
  final double value;
}

class FuelChartSeries {
  const FuelChartSeries({
    required this.kmPerLiter,
    required this.monthlyCost,
    required this.pricePerLiter,
    required this.distancePerTank,
  });

  final List<ChartPoint> kmPerLiter;
  final List<ChartPoint> monthlyCost;
  final List<ChartPoint> pricePerLiter;
  final List<ChartPoint> distancePerTank;
}

FuelChartSeries buildFuelCharts(List<FuelFill> fills) {
  final summary = summarizeFuel(fills);
  final sorted = [...fills]..sort((a, b) {
      final byDate = a.date.compareTo(b.date);
      if (byDate != 0) {
        return byDate;
      }
      return a.odometerKm.compareTo(b.odometerKm);
    });

  final monthly = <String, double>{};
  for (final fill in sorted) {
    final key =
        '${fill.date.year}/${fill.date.month.toString().padLeft(2, '0')}';
    monthly[key] = (monthly[key] ?? 0) + fill.totalCostTwd;
  }

  return FuelChartSeries(
    kmPerLiter: [
      for (final interval in summary.intervals)
        ChartPoint(
          label: '${interval.end.date.month}/${interval.end.date.day}',
          value: interval.kmPerLiter,
        ),
    ],
    monthlyCost: [
      for (final entry in monthly.entries)
        ChartPoint(label: entry.key.substring(5), value: entry.value),
    ],
    pricePerLiter: [
      for (final fill in sorted)
        ChartPoint(
          label: '${fill.date.month}/${fill.date.day}',
          value: fill.pricePerLiter,
        ),
    ],
    distancePerTank: [
      for (final interval in summary.intervals)
        ChartPoint(
          label: '${interval.end.date.month}/${interval.end.date.day}',
          value: interval.distanceKm,
        ),
    ],
  );
}

List<FuelFill> sampleScreenshotFills() {
  return [
    FuelFill(
      id: 'demo-1',
      date: DateTime(2026, 8, 3),
      odometerKm: 18240,
      liters: 38.2,
      totalCostTwd: 1184,
      fullTank: true,
    ),
    FuelFill(
      id: 'demo-2',
      date: DateTime(2026, 8, 21),
      odometerKm: 18690,
      liters: 36.4,
      totalCostTwd: 1147,
      fullTank: true,
    ),
    FuelFill(
      id: 'demo-3',
      date: DateTime(2026, 9, 8),
      odometerKm: 19110,
      liters: 18.0,
      totalCostTwd: 576,
      fullTank: false,
    ),
    FuelFill(
      id: 'demo-4',
      date: DateTime(2026, 9, 19),
      odometerKm: 19540,
      liters: 22.6,
      totalCostTwd: 734,
      fullTank: true,
    ),
    FuelFill(
      id: 'demo-5',
      date: DateTime(2026, 10, 6),
      odometerKm: 20020,
      liters: 37.8,
      totalCostTwd: 1247,
      fullTank: true,
    ),
    FuelFill(
      id: 'demo-6',
      date: DateTime(2026, 10, 28),
      odometerKm: 20480,
      liters: 35.1,
      totalCostTwd: 1176,
      fullTank: true,
    ),
    FuelFill(
      id: 'demo-7',
      date: DateTime(2026, 11, 16),
      odometerKm: 20930,
      liters: 36.9,
      totalCostTwd: 1255,
      fullTank: true,
    ),
    FuelFill(
      id: 'demo-8',
      date: DateTime(2026, 12, 5),
      odometerKm: 21370,
      liters: 34.5,
      totalCostTwd: 1180,
      fullTank: true,
    ),
  ];
}
