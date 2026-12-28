import 'package:material_ui/material_ui.dart';

import '../fuel/fuel_calculator.dart';
import '../models/models.dart';
import '../state/cockpit_controller.dart';
import '../theme/cockpit_theme.dart';
import 'layout_metrics.dart';

class FuelPage extends StatelessWidget {
  const FuelPage({super.key, required this.controller});

  final CockpitController controller;

  @override
  Widget build(BuildContext context) {
    final summary = controller.fuelSummary;
    final layout = CockpitLayout.of(context);
    return Container(
      decoration: BoxDecoration(
        color: CockpitColors.panel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: CockpitColors.line),
      ),
      padding: EdgeInsets.all(layout.short ? 8 : 12),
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
                height: layout.short ? 36 : 48,
                child: FilledButton(
                  onPressed: () => _edit(context, null),
                  child: const Text('新增加油'),
                ),
              ),
            ],
          ),
          SizedBox(height: layout.short ? 4 : 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _Stat(
                  label: '平均油耗',
                  value: summary.averageKmPerLiter == null
                      ? '尚無完整加油區間'
                      : '${summary.averageKmPerLiter!.toStringAsFixed(1)} km/L',
                ),
                _Stat(
                  label: '平均油耗',
                  value: summary.averageLitersPer100Km == null
                      ? '—'
                      : '${summary.averageLitersPer100Km!.toStringAsFixed(1)} L/100km',
                ),
                _Stat(
                  label: '累計油資',
                  value: 'NT\$ ${summary.totalCostTwd.toStringAsFixed(0)}',
                ),
                _Stat(
                  label: '每公里油資',
                  value: summary.costPerKm == null
                      ? '—'
                      : 'NT\$ ${summary.costPerKm!.toStringAsFixed(2)}',
                ),
              ],
            ),
          ),
          if (summary.hasOpenInterval)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                '已記錄部分加油 ${summary.pendingPartialLiters.toStringAsFixed(1)} L，需等到下次加滿才會計算油耗',
                style: const TextStyle(color: CockpitColors.amber),
              ),
            ),
          const SizedBox(height: 8),
          Expanded(
            child: controller.fuelFills.isEmpty
                ? const Center(
                    child: Text(
                      '還沒有加油紀錄。建議第一次先加滿，之後才能計算油耗。',
                      style: TextStyle(color: CockpitColors.muted, fontSize: 16),
                    ),
                  )
                : ListView.separated(
                    itemCount: controller.fuelFills.length,
                    separatorBuilder: (_, _) => const Divider(color: CockpitColors.line),
                    itemBuilder: (context, index) {
                      final fill = controller.fuelFills[index];
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        title: Text(
                          '${fill.date.year}/${fill.date.month}/${fill.date.day}   ${fill.odometerKm.toStringAsFixed(0)} km   ${fill.liters.toStringAsFixed(2)} L',
                          style: const TextStyle(fontSize: 18),
                        ),
                        subtitle: Text(
                          'NT\$ ${fill.totalCostTwd.toStringAsFixed(0)}   ${fill.pricePerLiter.toStringAsFixed(1)} 元/L   ${fill.fullTank ? '加滿' : '未加滿'}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              iconSize: 32,
                              onPressed: () => _edit(context, fill),
                              icon: const Icon(Icons.edit),
                            ),
                            IconButton(
                              iconSize: 32,
                              onPressed: () => _confirmDelete(context, fill),
                              icon: const Icon(Icons.delete, color: CockpitColors.warn),
                            ),
                          ],
                        ),
                      );
                    },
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

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 150,
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: CockpitColors.panelAlt,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: CockpitColors.muted, fontSize: 12)),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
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
