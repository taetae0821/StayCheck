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
    // 밝은 뉴트럴 배경 + 흰 카드. 올리브 기가 돌던 배경을 깨끗한 회백색으로.
    bg: Color(0xFFF7F8F7),
    card: Color(0xFFFFFFFF),
    tx: Color(0xFF14181A),
    mu: Color(0xFF5E6866),
    bd: Color(0xFFE9ECEA),
    pr: Color(0xFF1E2B2A),
    onpr: Color(0xFFFFFFFF),
    ac: Color(0xFFC6E584),
    ok: Color(0xFF2E7D46),
    co: Color(0xFFB45309),
    pe: Color(0xFF526070),
    no: Color(0xFFC02626),
    // 그라디언트는 배경과 같은 색으로 두어 평평하게 보이게 한다.
    grad0: Color(0xFFF7F8F7),
    grad1: Color(0xFFF7F8F7),
    disBg: Color(0xFFEDEFEE),
    disFg: Color(0xFF8A9390),
    disBd: Color(0xFFEDEFEE),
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
      fillColor: p.card,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: p.bd),
      ),
      // 입력칸은 테두리가 있어야 눌러 쓸 곳인 줄 안다: 카드 선보다 조금 진하게.
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: p.mu.withValues(alpha: .22)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: p.pr, width: 1.5),
      ),
    ),
  );
}
