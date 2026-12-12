import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/config/firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Waits until the saved sign-in is restored, so a signed-in user goes
  // straight home.
  await FirebaseAuth.instance.authStateChanges().first;
  runApp(const PocketInterviewApp());
}
