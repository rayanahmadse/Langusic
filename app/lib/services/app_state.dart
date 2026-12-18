import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import 'api_client.dart';
import 'auth_service.dart';

/// Who is signed in and their learning profile. Screens rebuild when it changes.
class AppState extends ChangeNotifier {
  AppState({required this.auth, required this.api});

  final AuthService auth;
  final ApiClient api;

  AppUser? user;
  UserProfile? profile;
  bool loading = true;

  Future<void> restore() async {
    user = await auth.currentUser();
    if (user != null) profile = await auth.loadProfile(user!);
    loading = false;
    notifyListeners();
  }

  Future<void> signUp(String email, String password) async {
    user = await auth.signUp(email, password);
    profile = null;
    notifyListeners();
  }

  Future<void> logIn(String email, String password) async {
    user = await auth.logIn(email, password);
    profile = await auth.loadProfile(user!);
    notifyListeners();
  }

  Future<void> saveProfile(UserProfile p) async {
    await auth.saveProfile(user!, p);
    profile = p;
    notifyListeners();
  }

  Future<void> logOut() async {
    await auth.logOut();
    user = null;
    profile = null;
    notifyListeners();
  }
}

/// Gives every screen access to [AppState] without passing it down by hand.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
