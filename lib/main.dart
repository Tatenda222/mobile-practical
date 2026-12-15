import 'package:flutter/material.dart';

import 'app/app.dart';
import 'app/dependencies.dart';
import 'core/key_value_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Read preferences before the first frame so the saved theme is applied
  // immediately (no flash of the wrong theme).
  final store = await PrefsKeyValueStore.create();
  final deps = AppDependencies.production(store);

  runApp(WiremitApp(deps: deps));

  // If the app was killed during identity capture, encrypted images may
  // be left behind. Remove them, off the startup path.
  deps.images.deleteAll().ignore();
}
