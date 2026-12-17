import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:langusic/main.dart';
import 'package:langusic/services/api_client.dart';
import 'package:langusic/services/app_state.dart';
import 'package:langusic/services/auth_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Screen flows from the documentation's test cases, using demo-mode accounts and a fake server.
void main() {
  late AppState state;

  Future<void> start(WidgetTester tester, {List<Map<String, dynamic>> results = const []}) async {
    SharedPreferences.setMockInitialValues({});
    final api = ApiClient(
      baseUrl: 'http://api.test',
      client: MockClient((_) async => http.Response(jsonEncode({'isLink': false, 'results': results}), 200)),
    );
    state = AppState(auth: LocalAuthService(), api: api);
    await tester.pumpWidget(LangusicApp(state: state, useGoogleFonts: false));
    await state.restore();
    await tester.pumpAndSettle();
  }

  Future<void> tapScrolled(WidgetTester tester, Key key) async {
    await tester.scrollUntilVisible(find.byKey(key), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byKey(key));
    await tester.pumpAndSettle();
  }

  Future<void> fillAndSubmit(WidgetTester tester, String email, String password) async {
    await tester.enterText(find.byKey(const Key('email')), email);
    await tester.enterText(find.byKey(const Key('password')), password);
    await tester.tap(find.byKey(const Key('submit')));
    await tester.pumpAndSettle();
  }

  testWidgets('empty log-in asks for email and password', (tester) async {
    await start(tester);
    await tester.tap(find.byKey(const Key('submit')));
    await tester.pumpAndSettle();
    expect(find.text('Enter your email address.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);
  });

  testWidgets('sign-up rejects a weak password', (tester) async {
    await start(tester);
    await tester.tap(find.text('Sign up').first);
    await tester.pumpAndSettle();
    await fillAndSubmit(tester, 'learner2@example.com', '123');
    expect(find.textContaining('too weak'), findsWidgets);
    expect(state.user, isNull);
  });

  testWidgets('sign up, set up Spanish Intermediate, home shows it', (tester) async {
    await start(tester);
    await tester.tap(find.text('Sign up').first);
    await tester.pumpAndSettle();
    await fillAndSubmit(tester, 'learner1@example.com', 'Test@12345');
    expect(find.text('Set up your learning'), findsOneWidget);

    await tester.tap(find.byKey(const Key('native')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Urdu').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('target-Spanish')));
    await tapScrolled(tester, const Key('level-intermediate'));
    await tester.pumpAndSettle();
    await tapScrolled(tester, const Key('saveSetup'));
    await tester.pumpAndSettle();

    expect(find.text('Learning: Spanish, Intermediate'), findsOneWidget);
  });

  testWidgets('log-in: unknown account, then wrong password', (tester) async {
    await start(tester);
    await fillAndSubmit(tester, 'nobody@example.com', 'Test@12345');
    expect(find.textContaining('No account was found'), findsOneWidget);

    await state.auth.signUp('learner1@example.com', 'Test@12345');
    await state.auth.logOut();
    await fillAndSubmit(tester, 'learner1@example.com', 'wrong password');
    expect(find.textContaining('Wrong password'), findsOneWidget);
    expect(state.user, isNull);
  });

  testWidgets('search with no matches says so', (tester) async {
    await start(tester);
    await tester.tap(find.text('Sign up').first);
    await tester.pumpAndSettle();
    await fillAndSubmit(tester, 'learner3@example.com', 'Test@12345');
    await tester.tap(find.byKey(const Key('native')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('target-French')));
    await tapScrolled(tester, const Key('level-beginner'));
    await tapScrolled(tester, const Key('saveSetup'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('searchField')), 'qwertyuiop12345zzzz');
    await tester.tap(find.byKey(const Key('searchButton')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('noResults')), findsOneWidget);
  });
}
