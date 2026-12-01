import 'package:flutter/material.dart';

/// 목업 CSS 변수(:root)를 그대로 옮긴 색상 팔레트.
class Pal {
  final bool dark;
  final Color page, bg, card, tx, mu, bd, pr, onpr, ac, ok, co, pe, no;
  final Color grad0, grad1, disBg, disFg, disBd;

  const Pal({
    required this.dark,
    required this.page,
    required this.bg,
    required this.card,
    required this.tx,
    required this.mu,
    required this.bd,
    required this.pr,
    required this.onpr,
    required this.ac,
    required this.ok,
    required this.co,
    required this.pe,
    required this.no,
    required this.grad0,
    required this.grad1,
    required this.disBg,
    required this.disFg,
    required this.disBd,
  });

  static const light = Pal(
    dark: false,
    page: Color(0xFFFFFFFF),
    bg: Color(0xFFF3F8E7),
    card: Color(0xFFFFFFFF),
    tx: Color(0xFF151C1B),
    mu: Color(0xFF5A6661),
    bd: Color(0xFFE3EADA),
    pr: Color(0xFF1E2B2A),
    onpr: Color(0xFFFFFFFF),
    ac: Color(0xFFC9E68B),
    ok: Color(0xFF2F7D3E),
    co: Color(0xFFB45309),
    pe: Color(0xFF475569),
    no: Color(0xFFB91C1C),
    grad0: Color(0xFFEAF5D2),
    grad1: Color(0xFFF1F8E2),
    disBg: Color(0xFFDDE4D5),
    disFg: Color(0xFF56625B),
    disBd: Color(0xFFCFD8C6),
  );

  static const night = Pal(
    dark: true,
    page: Color(0xFF07080A),
    bg: Color(0xFF0F1214),
    card: Color(0xFF171B1E),
    tx: Color(0xFFEEF2EF),
    mu: Color(0xFF9AA6A0),
    bd: Color(0xFF262C2F),
    pr: Color(0xFFC8F169),
    onpr: Color(0xFF0F1214),
    ac: Color(0xFFC6EA7D),
    ok: Color(0xFF4ADE80),
    co: Color(0xFFFBBF24),
    pe: Color(0xFFCBD5E1),
    no: Color(0xFFFCA5A5),
    grad0: Color(0xFF22301A),
    grad1: Color(0xFF131B15),
    disBg: Color(0xFF242A2D),
    disFg: Color(0xFFA3AEA8),
    disBd: Color(0xFF333B3F),
  );

  static Pal of(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark ? night : light;
}

/// 모드와 상관없이 쓰는 고정 색.
const ink = Color(0xFF15171C);
const deep = Color(0xFF1E2B2A);

/// 체크박스·완료 표시용 초록
const leaf = Color(0xFF5E9E2F);

ThemeData buildTheme(Brightness b) {
  final p = b == Brightness.dark ? Pal.night : Pal.light;
  return ThemeData(
    brightness: b,
    useMaterial3: true,
    scaffoldBackgroundColor: p.bg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: deep,
      brightness: b,
      primary: p.pr,
      onPrimary: p.onpr,
      surface: p.card,
    ),
    fontFamily: 'Noto Sans KR',
    textTheme: Typography.material2021().black.apply(
      bodyColor: p.tx,
      displayColor: p.tx,
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? leaf : null,
      ),
      checkColor: const WidgetStatePropertyAll(Colors.white),
      side: BorderSide(color: p.mu.withValues(alpha: .5), width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.bg,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: p.bd),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: p.bd),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: p.pr, width: 2),
      ),
    ),
  );
}
