import 'package:flutter/material.dart';

import '../data.dart';
import '../nav.dart';
import '../state.dart';
import '../widgets/art.dart';
import '../widgets/stay_row.dart';
import '../widgets/ui.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    final others = stays
        .where((x) => x.id != 'a' && (s.cat == '전체' || stayType[x.id] == s.cat))
        .toList();

    return AppPage(
      top: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
        child: Row(
          children: [
            const Logo(),
            const Spacer(),
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: p.card,
                shape: BoxShape.circle,
                border: Border.all(color: p.bd),
              ),
              child: Icon(
                Icons.notifications_none,
                size: 22,
                color: p.mu,
                semanticLabel: '알림',
              ),
            ),
          ],
        ),
      ),
      bottom: const RoleTabs('u', 'home'),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      children: [
        _SearchBar(text: '${s.loc} 숙소, 인원·학년으로 찾기'),
        const SizedBox(height: 20),
        Row(
          children: [
            const Expanded(child: H2('오늘의 추천 숙소', margin: EdgeInsets.zero)),
            const Muted('운영자 확인 09.07'),
          ],
        ),
        if (s.linkMade || s.submitted)
          CardBox(
            onTap: () => go(context, 't-status'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        '진행 중인 요청',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    switch (s.appr) {
                      1 => const VPill(V.ok, '승인'),
                      2 => const VPill(V.no, '반려'),
                      _ => const VPill(V.co, '확인 중'),
                    },
                  ],
                ),
                Muted('${s.stay.n} · 보호자 동의서'),
              ],
            ),
          ),
        const _Featured(),
        const H2('다른 숙소 둘러보기', margin: EdgeInsets.only(top: 22, bottom: 10)),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            children: [
              for (final c in const ['전체', '호텔', '펜션', '풀빌라', '게스트하우스'])
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChipX(
                    c,
                    round: true,
                    on: s.cat == c,
                    onTap: () => s.update(() => s.cat = c),
                  ),
                ),
            ],
          ),
        ),
        if (others.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Muted('이 유형의 숙소는 아직 없어요', align: TextAlign.center),
          )
        else
          for (final x in others) StayRow(x),
        const Disclaimer(),
      ],
    );
  }
}

class Logo extends StatelessWidget {
  const Logo({super.key});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 27,
          height: 27,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: p.pr,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '✓',
            style: TextStyle(
              color: p.onpr,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(width: 8),
        const Text(
          'StayCheck',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -.4,
          ),
        ),
      ],
    );
  }
}

class _SearchBar extends StatelessWidget {
  final String text;
  const _SearchBar({required this.text});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Material(
      color: p.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: p.bd),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => go(context, 'search'),
        child: SizedBox(
          height: 54,
          child: Row(
            children: [
              const SizedBox(width: 16),
              Icon(Icons.search, size: 20, color: p.mu),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  text,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.mu, fontSize: 15),
                ),
              ),
              Container(
                width: 42,
                height: 42,
                margin: const EdgeInsets.only(right: 6),
                decoration: BoxDecoration(
                  color: p.pr,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(Icons.tune, color: p.onpr, size: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 추천 숙소 카드 (.feat)
class _Featured extends StatelessWidget {
  const _Featured();

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    final a = stayById('a');
    return CardBox(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 14),
      radius: 22,
      onTap: () {
        s.update(() => s.cur = 'a');
        go(context, 'detail');
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 176,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RoomArt(rooms['a']![0]),
                  const Positioned(left: 10, top: 10, child: HeartBtn('a')),
                  Positioned(
                    right: 10,
                    top: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: p.dark ? const Color(0xE60F1214) : Colors.white,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '✓ 확인 완료',
                        style: TextStyle(
                          color: p.dark ? p.ok : const Color(0xFF15803D),
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            a.n,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          VPill(V.ok, '확인 점수 ${a.s}'),
                        ],
                      ),
                      Muted(loc['a']!),
                      Muted(a.r),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Muted('1박'),
                    Text(
                      '${a.p}원~',
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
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
