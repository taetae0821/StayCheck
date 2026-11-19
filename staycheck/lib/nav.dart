import 'package:flutter/material.dart';

/// 탭 루트 화면: 이동하면 스택을 비운다.
const tabRoots = {
  'home', 'search', 't-status', 'login', //
  'op-home', 'op-req', 'op-inq', 'staff-login', //
  'ad-home', 'ad-acc',
};

/// 목업의 go(h).
void go(BuildContext c, String route) {
  final nav = Navigator.of(c);
  if (tabRoots.contains(route)) {
    nav.pushNamedAndRemoveUntil(route, (_) => false);
  } else {
    nav.pushNamed(route);
  }
}

/// 뒤로 가기: 쌓인 화면이 있으면 pop, 없으면 지정한 화면으로.
void goBack(BuildContext c, String fallback) {
  final nav = Navigator.of(c);
  if (nav.canPop()) {
    nav.pop();
  } else {
    go(c, fallback);
  }
}

/// 목업의 짧은 페이드 + 위로 슬라이드 전환.
Route<void> fadeRoute(RouteSettings s, Widget page) => PageRouteBuilder(
      settings: s,
      transitionDuration: const Duration(milliseconds: 200),
      reverseTransitionDuration: const Duration(milliseconds: 150),
      pageBuilder: (_, _, _) => page,
      transitionsBuilder: (_, a, _, child) => FadeTransition(
        opacity: a,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, .01), end: Offset.zero)
              .animate(CurvedAnimation(parent: a, curve: Curves.easeOut)),
          child: child,
        ),
      ),
    );
