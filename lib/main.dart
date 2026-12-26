import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'core/services/notification_service.dart';
import 'core/services/windows_desktop_service.dart';
import 'core/utils/platform_info.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);

  if (PlatformInfo.isWindowsRuntime) {
    final startMinimized = args.contains('--minimized');
    await WindowsDesktopService.instance.initialize(
      startMinimized: startMinimized,
    );
  } else {
    await NotificationService.instance.initialize();
  }

  runApp(
    const ProviderScope(
      child: ArthaTechnoApp(),
    ),
  );
}
