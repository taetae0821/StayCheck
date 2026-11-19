import 'package:flutter/material.dart';

import 'nav.dart';
import 'routes.dart';
import 'state.dart';
import 'theme.dart';

void main() => runApp(StayCheckApp(state: AppState()));

class StayCheckApp extends StatelessWidget {
  final AppState state;
  const StayCheckApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) => AppScope(
        state: state,
        child: MaterialApp(
          title: 'StayCheck',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          initialRoute: 'home',
          onGenerateRoute: (s) {
            final b = routes[s.name] ?? routes['home']!;
            return fadeRoute(s, b());
          },
        ),
      );
}
