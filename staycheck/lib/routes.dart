import 'package:flutter/material.dart';

import 'widgets/ui.dart';

typedef ScreenBuilder = Widget Function();

/// 라우트 이름 → 화면. 목업의 R 객체.
final Map<String, ScreenBuilder> routes = {
  'home': () => const _Pending('홈'),
};

class _Pending extends StatelessWidget {
  final String name;
  const _Pending(this.name);
  @override
  Widget build(BuildContext context) =>
      AppPage(top: TopBar(name), children: const [Muted('준비 중이에요')]);
}
