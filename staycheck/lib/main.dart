import 'package:flutter/material.dart';

import 'data.dart';
import 'nav.dart';
import 'routes.dart';
import 'services/backend.dart';
import 'state.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 공공데이터 CSV(강릉시 숙박업)를 먼저 읽는다.
  await StayDb.load();
  // 관광공사 사진 정보는 로딩 화면(splash)에서 불러온다.
  // api_keys.json 에 Supabase 키가 있으면 DB에 저장한다.
  final backend = await Backend.init();
  final state = AppState(backend: backend);
  runApp(StayCheckApp(state: state, initialRoute: 'splash'));
}

class StayCheckApp extends StatelessWidget {
  final AppState state;
  final String initialRoute;
  const StayCheckApp({
    super.key,
    required this.state,
    this.initialRoute = 'home',
  });

  @override
  Widget build(BuildContext context) => AppScope(
    state: state,
    child: MaterialApp(
      title: 'StayCheck',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      initialRoute: initialRoute,
      // context.s 로 AppScope 를 구독해야 오류가 바뀔 때 다시 그려진다.
      builder: (context, child) => Stack(
        children: [
          ?child,
          if (context.s.syncError.isNotEmpty)
            Positioned(
              left: 12,
              right: 12,
              bottom: 90,
              child: SafeArea(
                child: Material(
                  color: const Color(0xFFB91C1C),
                  borderRadius: BorderRadius.circular(12),
                  child: ListTile(
                    dense: true,
                    textColor: Colors.white,
                    iconColor: Colors.white,
                    leading: const Icon(Icons.cloud_off),
                    title: Text('저장하지 못했어요: ${context.s.syncError}'),
                    trailing: IconButton(
                      tooltip: '닫기',
                      icon: const Icon(Icons.close),
                      onPressed: () => state.update(() => state.syncError = ''),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      onGenerateRoute: (s) {
        final b = routes[s.name] ?? routes['home']!;
        return fadeRoute(s, b());
      },
    ),
  );
}
