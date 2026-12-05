import 'package:flutter/material.dart';
import '../widgets/logo.dart';
import '../data.dart';
import '../nav.dart';
import '../state.dart';
import '../widgets/kit.dart';
import '../widgets/stay_row.dart';
import '../widgets/ui.dart';

const stayTypes = ['전체', '호텔', '펜션', '풀빌라', '게스트하우스', '모텔·여관'];

/// 카드·큰 사진 / 검색창. 작은 요소(썸네일 12, 태그 6)는 각자 정의.
const _rCard = 16.0;
const _rSearch = 14.0;

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    final feat = stayByName(featuredName) ?? stays.first;
    final all = s.listed
        .where((x) => x.id != feat.id && (s.cat == '전체' || x.type == s.cat))
        .toList();
    final others = all.take(8).toList();

    return AppPage(
      flat: p.bg,
      top: const Padding(
        padding: EdgeInsets.fromLTRB(20, 10, 20, 6),
        child: Row(
          children: [
            Logo(),
            Spacer(),
            RoundBtn(label: '알림', icon: Icons.notifications_none, size: 40),
          ],
        ),
      ),
      bottom: const RoleTabs('u', 'home', calm: true),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        const _SearchBar(text: '강릉 숙소 검색'),
        const SizedBox(height: 32),
        _SectionHead(
          '오늘의 추천 숙소',
          trailing: Muted(
            feat.policy == null
                ? '공공데이터 기준'
                : feat.policy!.source == 'survey'
                ? '숙소 문의 확인 ${feat.policy!.checked}'
                : '운영자 확인 ${feat.policy!.checked}',
            size: 12,
          ),
        ),
        if (s.linkMade || s.submitted)
          CardBox(
            margin: const EdgeInsets.only(top: 16),
            radius: _rCard,
            onTap: () => go(context, 't-status'),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: p.mu.withValues(alpha: .08),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.assignment_turned_in_outlined,
                    size: 20,
                    color: p.tx,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '진행 중인 요청',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Muted(s.stay.n, size: 12),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                switch (s.appr) {
                  1 => const VPill(V.ok, '승인'),
                  2 => const VPill(V.no, '반려'),
                  _ => const VPill(V.co, '확인 중'),
                },
                Icon(Icons.chevron_right, size: 20, color: p.mu),
              ],
            ),
          ),
        _Featured(feat),
        const SizedBox(height: 40),
        _SectionHead(
          '다른 숙소 둘러보기',
          trailing: all.length > others.length
              ? _TextLink(
                  '전체 보기',
                  onTap: () {
                    s.update(() {
                      s.searched = true;
                      s.query = '';
                      s.kinds = s.cat == '전체' ? {} : {s.cat};
                      s.locs = {};
                      s.budLo = 0;
                      s.budHi = AppState.budMax;
                      s.filter = [...V.values];
                      s.shown = 20;
                    });
                    go(context, 'results');
                  },
                )
              : null,
        ),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            children: [
              for (final c in stayTypes)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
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
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Column(
              children: [
                Icon(Icons.hotel_outlined, size: 28, color: p.mu),
                const SizedBox(height: 10),
                const Muted('이 유형의 숙소는 아직 없어요', align: TextAlign.center),
              ],
            ),
          )
        else
          for (final x in others) StayRow(x),
        const DataSource(),
        const _Notice(),
      ],
    );
  }
}

/// 섹션 제목 + 오른쪽 보조 요소(캡션 또는 텍스트 링크)
class _SectionHead extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const _SectionHead(this.title, {this.trailing});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: -.4,
        ),
      ),
      if (trailing != null) ...[
        const SizedBox(width: 12),
        Expanded(
          child: Align(alignment: Alignment.centerRight, child: trailing),
        ),
      ],
    ],
  );
}

/// "전체 보기 ›" 텍스트 버튼
class _TextLink extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _TextLink(this.label, {required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(left: 8, top: 8, bottom: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: p.tx,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Icon(Icons.chevron_right, size: 18, color: p.tx),
            ],
          ),
        ),
      ),
    );
  }
}

/// 데이터 출처: 한 줄. 연결 오류일 때만 상태를 덧붙인다.
class DataSource extends StatelessWidget {
  const DataSource({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    final open = StayDb.csvCount - StayDb.closedCount;
    return Padding(
      padding: const EdgeInsets.only(top: 36),
      child: Text(
        '강릉시 영업 $open곳 · 공공데이터'
        '${s.apiStatus == 'error' ? '\n사진 연결 실패' : ''}',
        textAlign: TextAlign.center,
        style: TextStyle(color: p.mu, fontSize: 11.5, height: 1.6),
      ),
    );
  }
}

/// 판정 안내: 한 줄
class _Notice extends StatelessWidget {
  const _Notice();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Text(
      '참고용 판정 · 예약 전 숙소에 확인하세요',
      textAlign: TextAlign.center,
      style: TextStyle(color: context.pal.mu, fontSize: 11.5, height: 1.6),
    ),
  );
}

/// 검색창 전체가 버튼이다.
class _SearchBar extends StatelessWidget {
  final String text;
  const _SearchBar({required this.text});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Semantics(
      button: true,
      label: text,
      excludeSemantics: true,
      // 테두리 없이 옅은 회색 면으로 검색창을 구분한다.
      child: Material(
        color: p.mu.withValues(alpha: .08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_rSearch),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(_rSearch),
          onTap: () => go(context, 'search'),
          child: SizedBox(
            height: 58,
            child: Row(
              children: [
                const SizedBox(width: 18),
                Icon(Icons.search, size: 22, color: p.tx),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: p.mu, fontSize: 15),
                  ),
                ),
                // 누르면 조건·필터를 고르는 검색 화면이 열린다
                Icon(Icons.tune, size: 20, color: p.tx),
                const SizedBox(width: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 추천 숙소: 사진 → 이름 → 위치 → 조건 → 가격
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
        borderRadius: BorderRadius.circular(_rCard),
        onTap: () {
          s.update(() => s.cur = a.id);
          go(context, 'detail');
        },
        child: Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 240,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(_rCard),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      StayPhoto(a, k: 2),
                      Positioned(left: 12, top: 12, child: PhotoBadge(a.v)),
                      Positioned(
                        right: 12,
                        top: 12,
                        child: HeartBtn(a.id, size: 36),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      a.n,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Semantics(
                    label: '확인 점수 ${a.s}',
                    excludeSemantics: true,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.verified_outlined, size: 14, color: p.mu),
                        const SizedBox(width: 3),
                        Text(
                          '확인 점수 ',
                          style: TextStyle(fontSize: 11.5, color: p.mu),
                        ),
                        Text(
                          '${a.s}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        IconText(Icons.place_outlined, a.loc, size: 13),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(Icons.check, size: 15, color: p.tx),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                a.r,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Muted('1박', size: 12),
                      Text(
                        '${a.p}원~',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.4,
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
