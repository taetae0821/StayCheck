import 'package:flutter/material.dart';

import '../data.dart';
import '../nav.dart';
import '../state.dart';
import '../theme.dart';
import 'art.dart';

extension PalCtx on BuildContext {
  Pal get pal => Pal.of(this);
}

/// 화면 공통 틀: 상단 띠/제목/단계 + 스크롤 본문 + 하단 고정 영역.
class AppPage extends StatelessWidget {
  final Widget? band, top, header, bottom;

  /// 오른쪽에서 열리는 패널 (검색 결과의 필터)
  final Widget? endDrawer;
  final List<Widget> children;
  final EdgeInsets padding;

  /// 지정하면 그라디언트 대신 단색 배경. 기본값(null)은 기존과 동일.
  final Color? flat;
  const AppPage({
    super.key,
    this.band,
    this.top,
    this.header,
    this.bottom,
    this.endDrawer,
    required this.children,
    this.padding = const EdgeInsets.fromLTRB(20, 16, 20, 28),
    this.flat,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Scaffold(
      endDrawer: endDrawer,
      body: DecoratedBox(
        decoration: flat != null
            ? BoxDecoration(color: flat)
            : BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [p.grad0, p.grad1, p.bg],
                  stops: const [0, .28, .62],
                ),
              ),
        child: Column(
          children: [
            ?band,
            Expanded(
              child: SafeArea(
                top: band == null,
                bottom: false,
                child: Column(
                  children: [
                    ?top,
                    ?header,
                    Expanded(
                      child: SingleChildScrollView(
                        padding: padding,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: children,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            ?bottom,
          ],
        ),
      ),
    );
  }
}

class TopBar extends StatelessWidget {
  final String title;
  final String? back, sub;
  final Widget? trailing;
  const TopBar(this.title, {super.key, this.back, this.trailing, this.sub});

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 56),
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
    child: Row(
      children: [
        if (back != null) ...[
          RoundBtn(
            label: '뒤로',
            icon: Icons.chevron_left,
            onTap: () => goBack(context, back!),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: title),
                if (sub != null)
                  TextSpan(
                    text: '  ·  $sub',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: sub != null ? 20 : 17,
              fontWeight: FontWeight.w800,
              letterSpacing: -.4,
            ),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// 흰 동그라미 아이콘 버튼 (뒤로 가기, 알림)
class RoundBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final bool border;
  const RoundBtn({
    super.key,
    required this.label,
    required this.icon,
    this.onTap,
    this.size = 38,
    this.border = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: p.dark ? const Color(0xD90F1214) : Colors.white,
        shape: CircleBorder(
          side: border ? BorderSide(color: p.bd) : BorderSide.none,
        ),
        elevation: 0,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox.square(
            dimension: size,
            child: Icon(icon, size: size * .58, color: p.tx),
          ),
        ),
      ),
    );
  }
}

class SquareBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final Widget child;
  final double size;
  const SquareBtn({
    super.key,
    required this.label,
    required this.onTap,
    required this.child,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: p.mu.withValues(alpha: .08),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: SizedBox.square(
            dimension: size,
            child: Center(
              child: DefaultTextStyle.merge(
                style: TextStyle(color: p.tx),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 목업 .btn / .btn.s
class Btn extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool secondary;
  final EdgeInsets margin;
  final IconData? icon;
  const Btn(
    this.label, {
    super.key,
    this.onTap,
    this.secondary = false,
    this.icon,
    this.margin = const EdgeInsets.symmetric(vertical: 8),
  });

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final dis = onTap == null;
    // 주 버튼만 브랜드색, 보조 버튼은 테두리 없는 옅은 회색 면.
    final bg = dis ? p.disBg : (secondary ? p.mu.withValues(alpha: .08) : p.ac);
    final fg = dis ? p.disFg : (secondary ? p.tx : deep);
    final text = Text(
      label,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: fg,
        fontWeight: secondary ? FontWeight.w700 : FontWeight.w800,
        fontSize: 15,
        letterSpacing: -.2,
      ),
    );
    return Padding(
      padding: margin,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: icon == null
                    ? text
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(icon, size: 18, color: fg),
                          const SizedBox(width: 6),
                          Flexible(child: text),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 버튼 2개 가로 배치 (오른쪽이 2배).
class TwoBtns extends StatelessWidget {
  final Btn left, right;
  final int leftFlex, rightFlex;
  const TwoBtns(
    this.left,
    this.right, {
    super.key,
    this.leftFlex = 1,
    this.rightFlex = 2,
  });

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(flex: leftFlex, child: left),
      const SizedBox(width: 8),
      Expanded(flex: rightFlex, child: right),
    ],
  );
}

/// 하단 고정 버튼 영역 (.fix)
class FixBar extends StatelessWidget {
  final List<Widget> children;
  const FixBar({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      decoration: BoxDecoration(
        color: p.card,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: p.dark ? .3 : .04),
            blurRadius: 12,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
      child: SafeArea(top: false, child: Row(children: children)),
    );
  }
}

/// 목업 .b 배지
class Pill extends StatelessWidget {
  final String text;
  final Color color;
  const Pill(this.text, this.color, {super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .1),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      text,
      style: TextStyle(
        color: color,
        fontSize: 12,
        height: 1.2,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class VPill extends StatelessWidget {
  final V v;
  final String? text;
  const VPill(this.v, [this.text, Key? key]) : super(key: key);

  @override
  Widget build(BuildContext context) =>
      Pill(text ?? v.label, v.color(context.pal));
}

/// 목업 .c 카드
class CardBox extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets margin, padding;
  final double radius;
  final Color? borderColor;
  const CardBox({
    super.key,
    required this.child,
    this.onTap,
    this.margin = const EdgeInsets.symmetric(vertical: 8),
    this.padding = const EdgeInsets.all(20),
    this.radius = 16,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: margin,
      child: Material(
        color: p.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          // 흰 카드와 회백색 배경의 대비만으로 구분한다. 강조할 때만 테두리.
          side: borderColor == null
              ? BorderSide.none
              : BorderSide(color: borderColor!, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// 목업 .bx 안내 박스. color가 없으면 중립(.bx.v).
class InfoBox extends StatelessWidget {
  final Widget child;
  final Color? color;
  const InfoBox({super.key, required this.child, this.color});

  InfoBox.text(String t, {Key? key, Color? color})
    : this(key: key, child: Text(t), color: color);

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.pal.tx;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: c.withValues(alpha: .07),
        borderRadius: BorderRadius.circular(12),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: c, fontSize: 13.5, height: 1.55),
        child: child,
      ),
    );
  }
}

/// 짙은 초록 안내 박스 (.ai / .bn)
class DarkNote extends StatelessWidget {
  final String title;
  final String body;
  final bool big;
  const DarkNote(this.title, this.body, {super.key, this.big = false});

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(vertical: 8),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: deep,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: big ? Colors.white : context.pal.ac,
            fontWeight: FontWeight.w700,
            fontSize: big ? 15 : 13,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          body,
          style: TextStyle(
            color: Colors.white.withValues(alpha: big ? .85 : 1),
            fontSize: 13,
          ),
        ),
      ],
    ),
  );
}

class H1 extends StatelessWidget {
  final String text;
  final TextAlign? align;
  const H1(this.text, {super.key, this.align});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      textAlign: align,
      style: const TextStyle(
        fontSize: 26,
        height: 1.3,
        fontWeight: FontWeight.w800,
        letterSpacing: -.8,
      ),
    ),
  );
}

class H2 extends StatelessWidget {
  final String text;
  final EdgeInsets margin;
  const H2(
    this.text, {
    super.key,
    this.margin = const EdgeInsets.only(top: 28, bottom: 12),
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: margin,
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w800,
        letterSpacing: -.3,
      ),
    ),
  );
}

class Muted extends StatelessWidget {
  final String text;
  final TextAlign? align;
  final double size;
  const Muted(this.text, {super.key, this.align, this.size = 13});
  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: align,
    style: TextStyle(color: context.pal.mu, fontSize: size, height: 1.55),
  );
}

/// 목업 rows(): 2열 표
class KVTable extends StatelessWidget {
  final List<(String, Object)> rows;
  final double keyWidth;
  const KVTable(this.rows, {super.key, this.keyWidth = 74});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Column(
      children: [
        for (final (k, v) in rows)
          // 줄 사이는 구분선 대신 여백으로 나눈다.
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: keyWidth,
                  child: Text(k, style: TextStyle(color: p.mu, fontSize: 13.5)),
                ),
                Expanded(
                  child: v is Widget
                      ? v
                      : Text(
                          '$v',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// 목업 .ch 칩
class ChoiceChipX extends StatelessWidget {
  final String label;
  final bool on;
  final VoidCallback? onTap;
  final bool round;
  const ChoiceChipX(
    this.label, {
    super.key,
    this.on = false,
    this.onTap,
    this.round = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final r = BorderRadius.circular(round ? 999 : 12);
    return Material(
      color: on ? p.pr : p.mu.withValues(alpha: .08),
      shape: RoundedRectangleBorder(borderRadius: r),
      child: InkWell(
        borderRadius: r,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: on ? p.onpr : p.tx,
                fontWeight: on ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 목업 ch1(): 단일/다중 선택 칩 그룹
class ChoiceGroup extends StatelessWidget {
  final List<String> options;
  final bool Function(String) isOn;
  final void Function(String) onTap;
  const ChoiceGroup({
    super.key,
    required this.options,
    required this.isOn,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      for (final o in options)
        ChoiceChipX(o, on: isOn(o), onTap: () => onTap(o)),
    ],
  );
}

/// 라벨 + 내용 (.f)
class Field extends StatelessWidget {
  final String label;
  final Widget child;
  final bool first;
  const Field(this.label, this.child, {super.key, this.first = false});

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: first ? 0 : 12, bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: context.pal.mu,
            ),
          ),
        ),
        child,
      ],
    ),
  );
}

/// 컨트롤러를 유지하는 입력창 (목업 fi()).
class TextIn extends StatefulWidget {
  final String value;
  final ValueChanged<String> onChanged;
  final TextInputType? keyboard;
  final bool obscure;
  final int minLines;
  final String? hint, semanticLabel;
  final int? maxLength;
  const TextIn({
    super.key,
    required this.value,
    required this.onChanged,
    this.keyboard,
    this.obscure = false,
    this.minLines = 1,
    this.hint,
    this.semanticLabel,
    this.maxLength,
  });

  @override
  State<TextIn> createState() => _TextInState();
}

class _TextInState extends State<TextIn> {
  late final c = TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(TextIn old) {
    super.didUpdateWidget(old);
    if (widget.value != c.text) c.text = widget.value;
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: TextField(
      controller: c,
      onChanged: widget.onChanged,
      keyboardType: widget.minLines > 1
          ? TextInputType.multiline
          : widget.keyboard,
      obscureText: widget.obscure,
      minLines: widget.minLines,
      maxLines: widget.minLines > 1 ? null : 1,
      maxLength: widget.maxLength,
      style: TextStyle(color: context.pal.tx, fontSize: 15),
      decoration: InputDecoration(
        hintText: widget.hint,
        labelText: null,
        counterText: '',
        semanticCounterText: widget.semanticLabel,
      ),
    ),
  );
}

/// 체크박스 줄 (.ck), boxed=true면 .qk 카드형
class CheckLine extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool boxed;
  const CheckLine(
    this.label, {
    super.key,
    required this.value,
    required this.onChanged,
    this.boxed = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final row = InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => onChanged(!value),
      child: Padding(
        padding: EdgeInsets.all(
          boxed ? 14 : 0,
        ).copyWith(top: boxed ? 14 : 6, bottom: boxed ? 14 : 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox.square(
              dimension: 22,
              child: Checkbox(
                value: value,
                onChanged: (v) => onChanged(v ?? false),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontSize: 14, height: 1.5),
              ),
            ),
          ],
        ),
      ),
    );
    if (!boxed) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: row,
      );
    }
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Material(type: MaterialType.transparency, child: row),
    );
  }
}

/// 단계 표시 (.stp)
class StepBar extends StatelessWidget {
  final int n;
  final List<String> labels;
  const StepBar(this.n, this.labels, {super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (var i = 0; i < labels.length; i++) ...[
                if (i > 0) const SizedBox(width: 4),
                Expanded(
                  child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: i < n ? p.pr : p.bd,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// 테스트 결제 안내 띠 (.band)
class TestBand extends StatelessWidget {
  const TestBand({super.key});
  @override
  Widget build(BuildContext context) => Container(
    color: context.pal.ac,
    padding: EdgeInsets.only(
      top: MediaQuery.paddingOf(context).top + 6,
      bottom: 6,
    ),
    width: double.infinity,
    child: const Text(
      '테스트 결제 · 실제로 돈이 빠져나가지 않아요',
      textAlign: TextAlign.center,
      style: TextStyle(color: ink, fontSize: 12, fontWeight: FontWeight.w800),
    ),
  );
}

/// 마스코트 + 제목 + 설명 + 버튼으로 된 빈 화면.
class EmptyState extends StatelessWidget {
  final String title;
  final String? msg;
  final Widget? action;
  final double topPad;
  const EmptyState(
    this.title, {
    super.key,
    this.msg,
    this.action,
    this.topPad = 40,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: topPad, bottom: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(child: Mascot(size: 120)),
        const SizedBox(height: 8),
        H1(title, align: TextAlign.center),
        if (msg != null) Muted(msg!, align: TextAlign.center),
        if (action != null) ...[const SizedBox(height: 8), action!],
      ],
    ),
  );
}

/// 판정 참고용 안내 문구
class Disclaimer extends StatelessWidget {
  const Disclaimer({super.key});
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.only(top: 12),
    child: Muted('판정은 참고용이에요. 예약 전 숙소에 직접 확인하세요.', align: TextAlign.center),
  );
}

/// 역할별 하단 탭바
class RoleTabs extends StatelessWidget {
  final String role; // u, o, a
  final String current;

  /// true면 선택 탭을 알약 대신 채운 아이콘 + 진한 색으로만 표시.
  final bool calm;
  const RoleTabs(this.role, this.current, {super.key, this.calm = false});

  static const _filled = {
    'home': Icons.home,
    'popular': Icons.local_fire_department,
    'login': Icons.person,
    'op-home': Icons.apartment,
    'op-req': Icons.check_circle,
    'op-inq': Icons.chat_bubble,
    'ad-home': Icons.grid_view_rounded,
    'ad-acc': Icons.group,
    'ad-req': Icons.add_business,
    'ad-inq': Icons.chat_bubble,
  };

  static const _tabs = {
    'u': [
      ('home', '홈', Icons.home_outlined),
      ('popular', '인기 숙소', Icons.local_fire_department_outlined),
      ('login', '내 정보', Icons.person_outline),
    ],
    'o': [
      ('op-home', '내 숙소', Icons.apartment_outlined),
      ('op-req', '승인 요청', Icons.check_circle_outline),
      ('op-inq', '문의함', Icons.chat_bubble_outline),
      ('staff-logout', '로그아웃', Icons.logout),
    ],
    'a': [
      ('ad-home', '대시보드', Icons.grid_view),
      ('ad-acc', '운영자 계정', Icons.group_outlined),
      ('ad-req', '등록 요청', Icons.add_business_outlined),
      ('ad-inq', '문의함', Icons.chat_bubble_outline),
      ('staff-logout', '로그아웃', Icons.logout),
    ],
  };

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final waiting = role == 'a' ? context.s.pendingStayRequests : 0;
    // 모든 역할이 같은 탭 스타일: 선택 탭은 채운 아이콘 + 진한 글자.
    // (calm 값은 예전 호출과 맞추려고 남겨 둔다.)
    return Container(
      // 윗선 없이 아주 옅은 그림자로만 본문과 나눈다.
      decoration: BoxDecoration(
        color: p.card,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: p.dark ? .3 : .04),
            blurRadius: 12,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (final (r, label, icon) in _tabs[role]!)
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    if (r == 'staff-logout') {
                      context.s.signOut();
                      go(context, 'start');
                    } else {
                      go(context, r);
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          // 관리자 알림: 승인 대기 중인 숙소 등록 요청 수
                          child: Badge(
                            isLabelVisible: r == 'ad-req' && waiting > 0,
                            label: Text('$waiting'),
                            child: Icon(
                              r == current ? (_filled[r] ?? icon) : icon,
                              size: 22,
                              color: r == current ? p.tx : p.mu,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          label,
                          style: TextStyle(
                            fontSize: 11,
                            color: r == current ? p.tx : p.mu,
                            fontWeight: r == current
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 찜 버튼
class HeartBtn extends StatelessWidget {
  final String id;
  final double size;
  const HeartBtn(this.id, {super.key, this.size = 32});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final on = s.fav[id] == true;
    final p = context.pal;
    return Semantics(
      button: true,
      label: '찜',
      selected: on,
      child: GestureDetector(
        onTap: () => s.toggleFav(id),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: p.dark ? const Color(0xD90F1214) : const Color(0xEEFFFFFF),
            shape: BoxShape.circle,
          ),
          child: Icon(
            on ? Icons.favorite : Icons.favorite_border,
            size: size * .5,
            color: p.dark ? p.tx : deep,
          ),
        ),
      ),
    );
  }
}
