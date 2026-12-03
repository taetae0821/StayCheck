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
      scrollBehavior: const FixedEdgeScroll(),
      // context.s 로 AppScope 를 구독해야 오류가 바뀔 때 다시 그려진다.
      // 저장 오류 알림. Navigator 바깥이라 Overlay가 없으므로
      // 툴팁(IconButton tooltip)·ListTile 같은 위젯을 쓰지 않는다.
      builder: (context, child) => Stack(
        children: [
          ?child,
          if (context.s.syncError.isNotEmpty)
            Positioned(
              left: 12,
              right: 12,
              bottom: 90,
              child: SafeArea(
                child: _SyncErrorBar(
                  message: context.s.syncError,
                  onClose: () => state.update(() => state.syncError = ''),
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

class _SyncErrorBar extends StatelessWidget {
  final String message;
  final VoidCallback onClose;
  const _SyncErrorBar({required this.message, required this.onClose});

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFFB91C1C),
    borderRadius: BorderRadius.circular(12),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 4, 6),
      child: Row(
        children: [
          const Icon(Icons.cloud_off, color: Colors.white, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '저장하지 못했어요: $message',
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          ),
          Semantics(
            button: true,
            label: '닫기',
            child: InkResponse(
              onTap: onClose,
              radius: 22,
              child: const Padding(
                padding: EdgeInsets.all(10),
                child: Icon(Icons.close, color: Colors.white, size: 20),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// 스크롤 끝에서 화면이 늘어나거나(안드로이드) 튕기지(iOS) 않고 딱 멈추게 한다.
class FixedEdgeScroll extends MaterialScrollBehavior {
  const FixedEdgeScroll();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const ClampingScrollPhysics();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}
