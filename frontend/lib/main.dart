import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'services/firebase_auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseAuthService.ensureInitialized();
  runApp(const YatrioApp());
}
