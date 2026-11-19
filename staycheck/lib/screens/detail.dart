import 'package:flutter/material.dart';

import '../data.dart';
import '../nav.dart';
import '../state.dart';
import '../widgets/art.dart';
import '../widgets/ui.dart';

class DetailScreen extends StatelessWidget {
  const DetailScreen({super.key});

  static const _vt = {
    V.ok: '입실 가능해요',
    V.co: '조건부로 입실할 수 있어요',
    V.pe: '숙소에 추가 확인이 필요해요',
    V.no: '이용할 수 없어요',
  };
  static const _steps = ['이용 불가', '추가 확인', '조건부 가능', '확인 완료'];

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    final st = s.stay, r = s.room, isA = st.id == 'a', v = st.v;
    final vc = v.color(p);
    final can = s.canBook;

    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Gallery(room: r),
                  Transform.translate(
                    offset: const Offset(0, -22),
                    child: Container(
                      decoration: BoxDecoration(
                        color: p.bg,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(24),
                        ),
                      ),
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  st.n,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Text(
                                '${s.price}원~',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          Muted('${loc[st.id]} · ${st.f}'),
                          // 판정 카드 (.vc)
                          CardBox(
                            margin: const EdgeInsets.symmetric(vertical: 14),
                            radius: 20,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: vc,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(switch (v) {
                                        V.no => Icons.close,
                                        V.ok => Icons.check,
                                        _ => Icons.priority_high,
                                      }, color: p.dark ? p.bg : Colors.white),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            v.label,
                                            style: const TextStyle(
                                              fontSize: 17,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          Muted(_vt[v]!),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    for (var i = 0; i < 4; i++) ...[
                                      if (i > 0) const SizedBox(width: 4),
                                      Expanded(
                                        child: Container(
                                          height: 6,
                                          decoration: BoxDecoration(
                                            color: i <= v.level ? vc : p.bd,
                                            borderRadius: BorderRadius.circular(
                                              3,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    for (var i = 0; i < 4; i++)
                                      Expanded(
                                        child: Text(
                                          _steps[i],
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: i == v.level ? p.tx : p.mu,
                                            fontWeight: i == v.level
                                                ? FontWeight.w700
                                                : FontWeight.w400,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Muted(st.r),
                              ],
                            ),
                          ),
                          // 확인 점수
                          CardBox(
                            margin: EdgeInsets.zero,
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    const Expanded(
                                      child: Text(
                                        '확인 점수',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${st.s}',
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const Muted(' / 100'),
                                  ],
                                ),
                                if (isA) ...[
                                  const SizedBox(height: 6),
                                  for (final (k, n) in scoreBars)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 5,
                                      ),
                                      child: Row(
                                        children: [
                                          SizedBox(
                                            width: 76,
                                            child: Text(
                                              k,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: p.mu,
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                              child: LinearProgressIndicator(
                                                value: n / 20,
                                                minHeight: 8,
                                                color: p.pr,
                                                backgroundColor: p.bd,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            '$n',
                                            style: const TextStyle(
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ],
                            ),
                          ),
                          DarkNote(
                            'AI 요약',
                            isA
                                ? '고등학생은 최대 6명까지 가능하고 전액 선결제예요. 취소·환불 규정은 결제 전에 꼭 확인하세요.'
                                : st.r,
                          ),
                          const H2('객실 선택'),
                          for (var i = 0; i < rooms[st.id]!.length; i++)
                            _RoomOption(index: i),
                          const H2('객실 정보'),
                          KVTable([
                            ('객실', r.n),
                            ('면적', r.z),
                            ('침구', r.bd),
                            ('인원', '기준 ${r.b}명 · 최대 ${r.m}명'),
                            ('시설', r.am),
                            ('입·퇴실', '15:00 / 11:00'),
                          ]),
                          if (s.ppl > r.m)
                            InfoBox.text(
                              '선택한 객실은 최대 ${r.m}명까지예요. 다른 객실을 골라 주세요.',
                              color: p.no,
                            ),
                          if (isA) ...[
                            const H2('필요 서류'),
                            const Text('· 보호자 동의서 (양식 자유)\n· 신분증 사본'),
                            const H2('인원 · 결제'),
                            Text('기준 ${r.b}명 / 최대 ${r.m}명 (선택한 객실)\n전액 선결제'),
                          ],
                          CardBox(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Muted('${r.n} · 1박'),
                                Text(
                                  '${s.price}원',
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const Muted('전화 010-0000-0000'),
                                Btn(
                                  '결제 전 확인하기',
                                  secondary: true,
                                  onTap: can
                                      ? () => go(context, 't-pay')
                                      : null,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          FixBar(
            children: [
              Expanded(
                child: Btn(
                  'AI 문의',
                  secondary: true,
                  margin: EdgeInsets.zero,
                  onTap: () => go(context, 'inquiry'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: Btn(
                  '동의서 링크 만들기',
                  margin: EdgeInsets.zero,
                  onTap: can ? () => go(context, 't-req') : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RoomOption extends StatelessWidget {
  final int index;
  const _RoomOption({required this.index});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    final x = rooms[s.cur]![index];
    final on = index == s.roomIdx;
    return CardBox(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(10),
      borderColor: on ? p.pr : null,
      onTap: () => s.update(() => s.roomSel[s.cur] = index),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            height: 68,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: RoomArt(x),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(x.n, style: const TextStyle(fontWeight: FontWeight.w700)),
                Muted('${x.z} · 기준 ${x.b} · 최대 ${x.m}명'),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${x.p}원',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    s.ppl <= x.m
                        ? const VPill(V.ok, '인원 가능')
                        : const VPill(V.no, '인원 초과'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 사진 3장 갤러리 (.gw.dg)
class _Gallery extends StatefulWidget {
  final Room room;
  const _Gallery({required this.room});

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  final c = PageController();
  int i = 0;

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  void _to(int d) => c.animateToPage(
    (i + d).clamp(0, 2),
    duration: const Duration(milliseconds: 250),
    curve: Curves.easeOut,
  );

  @override
  Widget build(BuildContext context) {
    const dim = Color(0xCC111111);
    final top = MediaQuery.paddingOf(context).top;
    final p = context.pal;
    Widget round(String label, String t, VoidCallback f, {double size = 36}) =>
        Semantics(
          button: true,
          label: label,
          child: GestureDetector(
            onTap: f,
            child: Container(
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: dim,
                shape: BoxShape.circle,
              ),
              child: Text(
                t,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  height: 1,
                ),
              ),
            ),
          ),
        );

    return AspectRatio(
      aspectRatio: 4 / 3,
      child: Stack(
        children: [
          PageView(
            controller: c,
            onPageChanged: (v) => setState(() => i = v),
            children: [for (var k = 0; k < 3; k++) RoomArt(widget.room, k: k)],
          ),
          Positioned(
            left: 14,
            top: top + 14,
            child: Semantics(
              button: true,
              label: '뒤로',
              child: GestureDetector(
                onTap: () => goBack(context, 'results'),
                child: Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: p.dark
                        ? const Color(0xD90F1214)
                        : const Color(0xEEFFFFFF),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '‹',
                    style: TextStyle(
                      fontSize: 22,
                      height: 1,
                      color: p.dark ? p.tx : const Color(0xFF12372F),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 8,
            top: 0,
            bottom: 22,
            child: Center(child: round('이전 사진', '‹', () => _to(-1))),
          ),
          Positioned(
            right: 8,
            top: 0,
            bottom: 22,
            child: Center(child: round('다음 사진', '›', () => _to(1))),
          ),
          Positioned(
            right: 14,
            top: top + 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 1),
              decoration: BoxDecoration(
                color: dim,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${i + 1} / 3',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
