import 'services/crash_monitor_service.dart';

import 'package:material_ui/material_ui.dart';

import 'app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  CrashMonitorService().install();
  runApp(const ShweYatApp());
}
