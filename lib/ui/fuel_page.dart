import 'package:material_ui/material_ui.dart';

import '../fuel/fuel_calculator.dart';
import '../fuel/fuel_charts.dart';
import '../models/models.dart';
import '../state/cockpit_controller.dart';
import '../theme/cockpit_theme.dart';
import 'fuel_charts_view.dart';
import 'layout_metrics.dart';

class FuelPage extends StatelessWidget {
  const FuelPage({super.key, required this.controller});

  final CockpitController controller;

  @override
  Widget build(BuildContext context) {
    final summary = controller.fuelSummary;
    final charts = buildFuelCharts(controller.fuelFills);
    final layout = CockpitLayout.of(context);
    return Container(
      decoration: cockpitPanelDecoration(),
      padding: EdgeInsets.all(layout.short ? 8 : 10),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                '油耗紀錄',
                style: TextStyle(
                  color: CockpitColors.cyan,
                  fontSize: layout.short ? 16 : 22,
                ),
              ),
              const Spacer(),
              SizedBox(
                height: layout.short ? 36 : 44,
                child: FilledButton(
                  onPressed: () => _edit(context, null),
                  child: const Text('新增加油'),
                ),
              ),
            ],
          ),
          SizedBox(height: layout.short ? 4 : 6),
          _SummaryRow(summary: summary, short: layout.short),
          if (summary.hasOpenInterval)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '已記錄部分加油 ${summary.pendingPartialLiters.toStringAsFixed(1)} L，需等到下次加滿才會計算油耗',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: CockpitColors.amber, fontSize: 12),
              ),
            ),
          const SizedBox(height: 6),
          Expanded(
            child: controller.fuelFills.isEmpty
                ? _EmptyFuel(onAdd: () => _edit(context, null))
                : layout.short
                    ? _FuelBody(
                        controller: controller,
                        charts: charts,
                        short: true,
                        onEdit: (fill) => _edit(context, fill),
                        onDelete: (fill) => _confirmDelete(context, fill),
                      )
                    : Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: _ChartGrid(charts: charts),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 2,
                            child: _FillList(
                              fills: controller.fuelFills,
                              onEdit: (fill) => _edit(context, fill),
                              onDelete: (fill) => _confirmDelete(context, fill),
                            ),
                          ),
                        ],
                      ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, FuelFill fill) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: CockpitColors.panel,
        title: const Text('刪除這筆加油紀錄？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('刪除')),
        ],
      ),
    );
    if (ok == true) {
      await controller.deleteFuel(fill.id);
    }
  }

  Future<void> _edit(BuildContext context, FuelFill? existing) async {
    final result = await showDialog<FuelFill>(
      context: context,
      builder: (context) => _FuelEditor(existing: existing),
    );
    if (result == null) {
      return;
    }
    try {
      await controller.saveFuel(result);
    } on FuelValidationException catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.summary, required this.short});

  final FuelSummary summary;
  final bool short;

  @override
  Widget build(BuildContext context) {
    final cards = [
      (
        '平均油耗',
        summary.averageKmPerLiter == null
            ? '尚無完整區間'
            : '${summary.averageKmPerLiter!.toStringAsFixed(1)} km/L',
      ),
      (
        '百公里油耗',
        summary.averageLitersPer100Km == null
            ? '—'
            : '${summary.averageLitersPer100Km!.toStringAsFixed(1)} L/100km',
      ),
      ('累計油資', 'NT\$ ${summary.totalCostTwd.toStringAsFixed(0)}'),
      (
        '每公里油資',
        summary.costPerKm == null
            ? '—'
            : 'NT\$ ${summary.costPerKm!.toStringAsFixed(2)}',
      ),
    ];
    return SizedBox(
      height: short ? 52 : 62,
      child: Row(
        children: [
          for (final card in cards)
            Expanded(
              child: Container(
                margin: const EdgeInsets.only(right: 6),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: CockpitColors.panelAlt,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      card.$1,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: CockpitColors.muted, fontSize: 11),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        card.$2,
                        maxLines: 1,
                        style: TextStyle(
                          color: CockpitColors.text,
                          fontSize: short ? 13 : 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _EmptyFuel extends StatelessWidget {
  const _EmptyFuel({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final short = CockpitLayout.of(context).short;
    return Center(
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.local_gas_station,
                size: short ? 28 : 42,
                color: CockpitColors.cyan,
              ),
              SizedBox(height: short ? 4 : 8),
              Text(
                '還沒有加油紀錄',
                style: TextStyle(
                  color: CockpitColors.text,
                  fontSize: short ? 16 : 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '建議第一次先加滿。之後每次加滿，就能算出這箱油的 km/L、每箱里程與油價趨勢。',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: CockpitColors.muted,
                  fontSize: short ? 12 : 14,
                ),
              ),
              SizedBox(height: short ? 6 : 10),
              FilledButton(onPressed: onAdd, child: const Text('記錄第一次加油')),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChartGrid extends StatelessWidget {
  const _ChartGrid({required this.charts});

  final FuelChartSeries charts;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Row(
            children: [
              Expanded(
                child: FuelChartCard(
                  title: '油耗趨勢',
                  points: charts.kmPerLiter,
                  unit: 'km/L',
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: FuelChartCard(
                  title: '每月油資',
                  points: charts.monthlyCost,
                  unit: '新台幣',
                  bars: true,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: Row(
            children: [
              Expanded(
                child: FuelChartCard(
                  title: '油價趨勢',
                  points: charts.pricePerLiter,
                  unit: '元/L',
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: FuelChartCard(
                  title: '每箱里程',
                  points: charts.distancePerTank,
                  unit: '公里',
                  bars: true,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FuelBody extends StatelessWidget {
  const _FuelBody({
    required this.controller,
    required this.charts,
    required this.short,
    required this.onEdit,
    required this.onDelete,
  });

  final CockpitController controller;
  final FuelChartSeries charts;
  final bool short;
  final ValueChanged<FuelFill> onEdit;
  final ValueChanged<FuelFill> onDelete;

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        SizedBox(height: 150, child: _ChartGrid(charts: charts)),
        const SizedBox(height: 6),
        for (final fill in controller.fuelFills)
          _FillTile(fill: fill, onEdit: onEdit, onDelete: onDelete),
      ],
    );
  }
}

class _FillList extends StatelessWidget {
  const _FillList({
    required this.fills,
    required this.onEdit,
    required this.onDelete,
  });

  final List<FuelFill> fills;
  final ValueChanged<FuelFill> onEdit;
  final ValueChanged<FuelFill> onDelete;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      itemCount: fills.length,
      separatorBuilder: (_, _) => Divider(color: CockpitColors.line, height: 8),
      itemBuilder: (context, index) {
        return _FillTile(
          fill: fills[index],
          onEdit: onEdit,
          onDelete: onDelete,
        );
      },
    );
  }
}

class _FillTile extends StatelessWidget {
  const _FillTile({
    required this.fill,
    required this.onEdit,
    required this.onDelete,
  });

  final FuelFill fill;
  final ValueChanged<FuelFill> onEdit;
  final ValueChanged<FuelFill> onDelete;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      title: Text(
        '${fill.date.month}/${fill.date.day}  ${fill.odometerKm.toStringAsFixed(0)} km',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: CockpitColors.text, fontSize: 14),
      ),
      subtitle: Text(
        '${fill.liters.toStringAsFixed(1)} L · NT\$ ${fill.totalCostTwd.toStringAsFixed(0)} · ${fill.fullTank ? '加滿' : '未加滿'}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: CockpitColors.muted, fontSize: 12),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () => onEdit(fill),
            icon: const Icon(Icons.edit, size: 20),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () => onDelete(fill),
            icon: Icon(Icons.delete, size: 20, color: CockpitColors.warn),
          ),
        ],
      ),
    );
  }
}

class _FuelEditor extends StatefulWidget {
  const _FuelEditor({this.existing});

  final FuelFill? existing;

  @override
  State<_FuelEditor> createState() => _FuelEditorState();
}

class _FuelEditorState extends State<_FuelEditor> {
  late final TextEditingController odometer;
  late final TextEditingController liters;
  late final TextEditingController amount;
  late DateTime date;
  late bool fullTank;
  bool useUnitPrice = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    odometer = TextEditingController(
      text: existing == null ? '' : existing.odometerKm.toStringAsFixed(0),
    );
    liters = TextEditingController(
      text: existing == null ? '' : existing.liters.toStringAsFixed(2),
    );
    amount = TextEditingController(
      text: existing == null ? '' : existing.totalCostTwd.toStringAsFixed(0),
    );
    date = existing?.date ?? DateTime.now();
    fullTank = existing?.fullTank ?? true;
  }

  @override
  void dispose() {
    odometer.dispose();
    liters.dispose();
    amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: CockpitColors.panel,
      title: Text(widget.existing == null ? '新增加油' : '編輯加油'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text('日期 ${date.year}/${date.month}/${date.day}'),
                trailing: const Icon(Icons.calendar_month),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: date,
                    firstDate: DateTime(2010),
                    lastDate: DateTime.now().add(const Duration(days: 1)),
                  );
                  if (picked != null) {
                    setState(() => date = picked);
                  }
                },
              ),
              TextField(
                controller: odometer,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: '里程（km）'),
              ),
              TextField(
                controller: liters,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: '公升'),
              ),
              SwitchListTile(
                title: Text(useUnitPrice ? '輸入每公升單價' : '輸入總金額（新台幣）'),
                value: useUnitPrice,
                onChanged: (value) => setState(() => useUnitPrice = value),
              ),
              TextField(
                controller: amount,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: useUnitPrice ? '單價（元/L）' : '總金額（元）',
                ),
              ),
              SwitchListTile(
                title: const Text('這次有加滿'),
                value: fullTank,
                onChanged: (value) => setState(() => fullTank = value),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
        FilledButton(onPressed: _save, child: const Text('儲存')),
      ],
    );
  }

  void _save() {
    final odo = double.tryParse(odometer.text.trim());
    final lit = double.tryParse(liters.text.trim());
    final money = double.tryParse(amount.text.trim());
    if (odo == null || lit == null || money == null) {
      return;
    }
    final total = useUnitPrice ? money * lit : money;
    Navigator.pop(
      context,
      FuelFill(
        id: widget.existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        date: date,
        odometerKm: odo,
        liters: lit,
        totalCostTwd: total,
        fullTank: fullTank,
      ),
    );
  }
}
