import '../models/models.dart';

class FuelValidationException implements Exception {
  FuelValidationException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Full-tank to full-tank economy. Partial fills after a full tank are added
/// to the liters consumed at the next full tank. Fills before the first full
/// tank are stored but excluded from economy.
FuelSummary summarizeFuel(List<FuelFill> fills) {
  final sorted = [...fills]..sort((a, b) {
      final byOdo = a.odometerKm.compareTo(b.odometerKm);
      if (byOdo != 0) {
        return byOdo;
      }
      return a.date.compareTo(b.date);
    });

  final intervals = <FuelInterval>[];
  FuelFill? lastFull;
  var pendingLiters = 0.0;
  var pendingCost = 0.0;

  for (final fill in sorted) {
    if (lastFull == null) {
      if (fill.fullTank) {
        lastFull = fill;
      }
      continue;
    }

    pendingLiters += fill.liters;
    pendingCost += fill.totalCostTwd;

    if (!fill.fullTank) {
      continue;
    }

    final distance = fill.odometerKm - lastFull.odometerKm;
    if (distance > 0 && pendingLiters > 0) {
      intervals.add(
        FuelInterval(
          start: lastFull,
          end: fill,
          distanceKm: distance,
          liters: pendingLiters,
          costTwd: pendingCost,
        ),
      );
    }
    lastFull = fill;
    pendingLiters = 0;
    pendingCost = 0;
  }

  final totalDistance =
      intervals.fold<double>(0, (sum, item) => sum + item.distanceKm);
  final intervalLiters =
      intervals.fold<double>(0, (sum, item) => sum + item.liters);
  final intervalCost =
      intervals.fold<double>(0, (sum, item) => sum + item.costTwd);
  final totalCost = fills.fold<double>(0, (sum, item) => sum + item.totalCostTwd);
  final totalLiters = fills.fold<double>(0, (sum, item) => sum + item.liters);

  return FuelSummary(
    intervals: intervals,
    averageKmPerLiter:
        intervalLiters > 0 && totalDistance > 0 ? totalDistance / intervalLiters : null,
    averageLitersPer100Km: intervalLiters > 0 && totalDistance > 0
        ? intervalLiters / totalDistance * 100
        : null,
    totalCostTwd: totalCost,
    totalLiters: totalLiters,
    costPerKm: totalDistance > 0 ? intervalCost / totalDistance : null,
    pendingPartialLiters: pendingLiters,
    hasOpenInterval: lastFull != null && pendingLiters > 0,
  );
}

void validateFuelFill({
  required double odometerKm,
  required double liters,
  required double totalCostTwd,
  required List<FuelFill> existing,
  String? editingId,
}) {
  if (odometerKm < 0) {
    throw FuelValidationException('里程不可為負數');
  }
  if (liters <= 0) {
    throw FuelValidationException('加油公升數必須大於 0');
  }
  if (totalCostTwd < 0) {
    throw FuelValidationException('金額不可為負數');
  }

  final others = existing.where((item) => item.id != editingId).toList()
    ..sort((a, b) => a.odometerKm.compareTo(b.odometerKm));
  if (others.isEmpty) {
    return;
  }

  final previous = others.where((item) => item.odometerKm <= odometerKm);
  final next = others.where((item) => item.odometerKm >= odometerKm);
  if (previous.isNotEmpty && odometerKm < previous.last.odometerKm) {
    throw FuelValidationException('里程不可小於先前紀錄');
  }
  if (next.isNotEmpty &&
      previous.isNotEmpty &&
      odometerKm > next.first.odometerKm &&
      next.first.odometerKm != previous.last.odometerKm) {
    throw FuelValidationException('里程必須介於前後紀錄之間');
  }
}
