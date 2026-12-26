import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'state/palette_controller.dart';
import 'theme/arena_silicio_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(ArenaTokens.overlayStyle);

  final controller = PaletteController();
  await controller.init(
    deviceLocale: WidgetsBinding.instance.platformDispatcher.locale,
  );

  runApp(MoodtoneApp(controller: controller));
}
