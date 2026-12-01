import 'package:flutter/material.dart';

import 'data.dart';
import 'nav.dart';
import 'routes.dart';
import 'state.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 공공데이터 CSV(강릉시 숙박업)를 읽고, 관광공사 API로 사진을 붙인다.
  await StayDb.load();
  final state = AppState()..loadTour();
  runApp(StayCheckApp(state: state));
}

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
