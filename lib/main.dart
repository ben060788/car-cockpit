import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'state/cockpit_controller.dart';
import 'theme/cockpit_theme.dart';
import 'ui/cockpit_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const Mazda3CockpitApp());
}

class Mazda3CockpitApp extends StatefulWidget {
  const Mazda3CockpitApp({super.key});

  @override
  State<Mazda3CockpitApp> createState() => _Mazda3CockpitAppState();
}

class _Mazda3CockpitAppState extends State<Mazda3CockpitApp> {
  final controller = CockpitController();

  @override
  void initState() {
    super.initState();
    controller.start();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '馬自達3 座艙',
      debugShowCheckedModeBanner: false,
      theme: buildCockpitTheme(),
      home: CockpitShell(controller: controller),
    );
  }
}
