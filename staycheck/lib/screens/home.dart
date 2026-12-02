import 'package:flutter/material.dart';

import '../data.dart';
import '../nav.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/kit.dart';
import '../widgets/stay_row.dart';
import '../widgets/ui.dart';

const stayTypes = ['전체', '호텔', '펜션', '풀빌라', '게스트하우스', '모텔·여관'];

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final feat = stayByName(featuredName) ?? stays.first;
    final all = stays
        .where((x) => x.id != feat.id && (s.cat == '전체' || x.type == s.cat))
        .toList();
    final others = all.take(8).toList();

    return AppPage(
      top: const Padding(
        padding: EdgeInsets.fromLTRB(20, 10, 20, 8),
        child: Row(
          children: [
            Logo(),
            Spacer(),
            RoundBtn(
              label: '알림',
              icon: Icons.notifications_none,
              border: true,
              size: 36,
            ),
          ],
        ),
      ),
      bottom: const RoleTabs('u', 'home'),
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
      children: [
        const _SearchBar(text: '강릉 숙소, 인원·학년으로 찾기'),
        const SizedBox(height: 22),
        Row(
          children: [
            const Expanded(child: H2('오늘의 추천 숙소', margin: EdgeInsets.zero)),
            Muted(
              feat.policy == null
                  ? '공공데이터 기준'
                  : feat.policy!.source == 'survey'
                  ? '숙소 문의 확인 ${feat.policy!.checked}'
                  : '운영자 확인 ${feat.policy!.checked}',
              size: 12,
            ),
          ],
        ),
        if (s.linkMade || s.submitted)
          CardBox(
            margin: const EdgeInsets.only(top: 12),
            onTap: () => go(context, 't-status'),
            child: Row(
              children: [
                const Icon(Icons.assignment_turned_in_outlined, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '진행 중인 요청',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Muted('${s.stay.n} · 보호자 동의서', size: 12),
                    ],
                  ),
                ),
                switch (s.appr) {
                  1 => const VPill(V.ok, '승인'),
                  2 => const VPill(V.no, '반려'),
                  _ => const VPill(V.co, '확인 중'),
                },
              ],
            ),
          ),
        _Featured(feat),
        const H2('다른 숙소 둘러보기', margin: EdgeInsets.only(top: 26, bottom: 10)),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            children: [
              for (final c in stayTypes)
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
        const SizedBox(height: 6),
        if (others.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Muted('이 유형의 숙소는 아직 없어요', align: TextAlign.center),
          )
        else
          for (final x in others) StayRow(x),
        if (all.length > others.length)
          Center(
            child: LinkBtn(
              '${s.cat == '전체' ? '' : '${s.cat} '}${all.length}곳 모두 보기',
              icon: Icons.arrow_forward,
              onTap: () {
                s.update(() {
                  s.searched = true;
                  s.kind = s.cat;
                  s.loc = '전체';
                  s.bud = '';
                  s.filter = [...V.values];
                  s.shown = 20;
                });
                go(context, 'results');
              },
            ),
          ),
        const DataSource(),
        const Disclaimer(),
      ],
    );
  }
}

/// 데이터 출처와 API 연결 상태
class DataSource extends StatelessWidget {
  const DataSource({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    final api = switch (s.apiStatus) {
      'ok' => '한국관광공사 TourAPI · ${s.apiMsg}',
      'loading' => '한국관광공사 TourAPI에서 사진을 불러오는 중…',
      'error' => '한국관광공사 TourAPI 연결 실패 · ${s.apiMsg}',
      'off' => '한국관광공사 TourAPI 키가 없어 사진 대신 일러스트를 보여 줘요',
      _ => '',
    };
    return Container(
      margin: const EdgeInsets.only(top: 18),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.mu.withValues(alpha: .06),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.dataset_outlined, size: 16, color: p.mu),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'CSV · 행정안전부 숙박업 인허가 정보(강원 강릉시) '
              '${StayDb.csvCount}곳 중 영업 ${StayDb.csvCount - StayDb.closedCount}곳'
              '${StayDb.apiCount > 0 ? ' · API 추가 ${StayDb.apiCount}곳' : ''}'
              '${api.isEmpty ? '' : '\n$api'}',
              style: TextStyle(color: p.mu, fontSize: 11.5, height: 1.5),
            ),
          ),
        ],
      ),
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
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: p.pr,
            borderRadius: BorderRadius.circular(7),
          ),
          child: Icon(Icons.check, size: 18, color: p.onpr),
        ),
        const SizedBox(width: 8),
        const Text(
          'StayCheck',
          style: TextStyle(
            fontSize: 18,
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
        borderRadius: BorderRadius.circular(999),
        side: BorderSide(color: p.tx.withValues(alpha: .7), width: 1.2),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => go(context, 'search'),
        child: SizedBox(
          height: 50,
          child: Row(
            children: [
              const SizedBox(width: 16),
              Icon(Icons.search, size: 20, color: p.mu),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  text,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.mu, fontSize: 14),
                ),
              ),
              Container(
                width: 36,
                height: 36,
                margin: const EdgeInsets.only(right: 7),
                decoration: BoxDecoration(color: p.pr, shape: BoxShape.circle),
                child: Icon(Icons.tune, color: p.onpr, size: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 추천 숙소: 큰 사진 + 아래에 이름·점수·위치·사유·요금
class _Featured extends StatelessWidget {
  final Stay a;
  const _Featured(this.a);

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    return Semantics(
      button: true,
      label: '${a.n} 상세 보기',
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          s.update(() => s.cur = a.id);
          go(context, 'detail');
        },
        child: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 190,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      StayPhoto(a, k: 2),
                      Positioned(left: 10, top: 10, child: HeartBtn(a.id)),
                      Positioned(right: 10, top: 10, child: PhotoBadge(a.v)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      a.n,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.4,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: p.ac.withValues(alpha: .55),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.check, size: 13, color: deep),
                        const SizedBox(width: 3),
                        Text(
                          '확인 점수 ${a.s}',
                          style: const TextStyle(
                            color: deep,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        IconText(Icons.place_outlined, a.loc, size: 12),
                        const SizedBox(height: 2),
                        Text(
                          a.r,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Muted('1박', size: 11),
                      Text(
                        '${a.p}원~',
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
