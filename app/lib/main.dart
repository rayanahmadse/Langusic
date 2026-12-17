import 'package:material_ui/material_ui.dart';

import 'core/theme.dart';
import 'widgets/common.dart';

/// Starting point shared by the team. Each member's pull request replaces or adds screens;
/// the accounts pull request (S1-1) replaces this file with the real app start-up.
void main() => runApp(const LangusicApp());

class LangusicApp extends StatelessWidget {
  const LangusicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Langusic',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [LogoMark(), SizedBox(height: 16), Text('Learn a language from the songs you love.')],
            ),
          ),
        ),
      ),
    );
  }
}
