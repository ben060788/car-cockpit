import 'package:flutter_test/flutter_test.dart';
import 'package:mazda3_cockpit/fuel/fuel_charts.dart';
import 'package:mazda3_cockpit/models/models.dart';

void main() {
  test('builds chart series from full-tank intervals', () {
    final fills = [
      FuelFill(
        id: '1',
        date: DateTime(2026, 8, 1),
        odometerKm: 1000,
        liters: 40,
        totalCostTwd: 1200,
        fullTank: true,
      ),
      FuelFill(
        id: '2',
        date: DateTime(2026, 8, 20),
        odometerKm: 1400,
        liters: 32,
        totalCostTwd: 1024,
        fullTank: true,
      ),
      FuelFill(
        id: '3',
        date: DateTime(2026, 9, 2),
        odometerKm: 1800,
        liters: 30,
        totalCostTwd: 990,
        fullTank: true,
      ),
    ];
    final charts = buildFuelCharts(fills);
    expect(charts.kmPerLiter, hasLength(2));
    expect(charts.distancePerTank.first.value, 400);
    expect(charts.monthlyCost, hasLength(2));
    expect(charts.pricePerLiter, hasLength(3));
  });
}
