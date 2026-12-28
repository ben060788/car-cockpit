import 'package:flutter_test/flutter_test.dart';
import 'package:mazda3_cockpit/fuel/fuel_calculator.dart';
import 'package:mazda3_cockpit/models/models.dart';

FuelFill fill({
  required String id,
  required double odo,
  required double liters,
  required double cost,
  required bool full,
}) {
  return FuelFill(
    id: id,
    date: DateTime(2026, 1, int.parse(id)),
    odometerKm: odo,
    liters: liters,
    totalCostTwd: cost,
    fullTank: full,
  );
}

void main() {
  test('partial fills wait until the next full tank', () {
    final summary = summarizeFuel([
      fill(id: '1', odo: 10000, liters: 40, cost: 1200, full: true),
      fill(id: '2', odo: 10300, liters: 20, cost: 600, full: false),
      fill(id: '3', odo: 10600, liters: 25, cost: 750, full: true),
    ]);

    expect(summary.intervals, hasLength(1));
    expect(summary.intervals.first.distanceKm, 600);
    expect(summary.intervals.first.liters, 45);
    expect(summary.averageKmPerLiter, closeTo(600 / 45, 0.001));
    expect(summary.averageLitersPer100Km, closeTo(7.5, 0.001));
    expect(summary.totalCostTwd, 2550);
    expect(summary.costPerKm, closeTo(1350 / 600, 0.001));
  });

  test('open partial interval is not averaged yet', () {
    final summary = summarizeFuel([
      fill(id: '1', odo: 10000, liters: 40, cost: 1200, full: true),
      fill(id: '2', odo: 10200, liters: 15, cost: 450, full: false),
    ]);
    expect(summary.intervals, isEmpty);
    expect(summary.averageKmPerLiter, isNull);
    expect(summary.hasOpenInterval, isTrue);
    expect(summary.pendingPartialLiters, 15);
  });
}
