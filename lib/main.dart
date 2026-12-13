import 'package:flutter/widgets.dart';

import 'app/launch_native.dart'
    if (dart.library.js_interop) 'app/launch_web.dart'
    as launcher;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  launcher.launchApp();
}
