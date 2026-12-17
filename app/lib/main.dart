import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'core/config.dart';
import 'core/theme.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'screens/setup_screen.dart';
import 'services/api_client.dart';
import 'services/app_state.dart';
import 'services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AuthService auth;
  if (AppConfig.firebaseConfigured) {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: AppConfig.firebaseApiKey,
        appId: AppConfig.firebaseAppId,
        messagingSenderId: AppConfig.firebaseSenderId,
        projectId: AppConfig.firebaseProjectId,
        authDomain: AppConfig.firebaseAuthDomain,
      ),
    );
    auth = FirebaseAuthService();
  } else {
    auth = LocalAuthService();
  }
  final state = AppState(auth: auth, api: ApiClient());
  runApp(LangusicApp(state: state));
  state.restore();
}

class LangusicApp extends StatelessWidget {
  const LangusicApp({super.key, required this.state, this.useGoogleFonts = true});

  final AppState state;
  final bool useGoogleFonts;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: MaterialApp(
        title: 'Langusic',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(useGoogleFonts: useGoogleFonts),
        home: const _Root(),
      ),
    );
  }
}

/// Sends the learner to log in, to language setup, or home, depending on their state.
class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    if (state.loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (state.user == null) return const AuthScreen();
    if (state.profile == null) return const SetupScreen();
    return const HomeScreen();
  }
}
