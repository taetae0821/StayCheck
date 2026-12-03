import 'package:flutter/material.dart';

import '../data.dart';
import '../nav.dart';
import '../state.dart';
import '../widgets/stay_row.dart';
import 'home.dart' show stayTypes;
import '../widgets/ui.dart';

class SearchScreen extends StatelessWidget {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return AppPage(
      top: const TopBar('숙소 검색'),
      bottom: const RoleTabs('u', 'search'),
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
      children: [
        const H1('어떤 숙소를\n찾으세요?'),
        Muted(
          'StayCheck에 등록된 강릉 숙소 ${context.s.listed.length}곳 중에서 조건에 맞는 곳의 입실 판정을 보여 드려요.',
          size: 14,
        ),
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Field(
                '지역 · 강릉시',
                first: true,
                ChoiceGroup(
                  options: s.dongs,
                  isOn: (v) => s.loc == v,
                  onTap: (v) => s.update(() => s.loc = v),
                ),
              ),
              Field(
                '숙소 유형',
                ChoiceGroup(
                  options: stayTypes,
                  isOn: (v) => s.kind == v,
                  onTap: (v) => s.update(() => s.kind = v),
                ),
              ),
              Field(
                '인원',
                Row(
                  children: [
                    SquareBtn(
                      label: '줄이기',
                      size: 44,
                      onTap: () =>
                          s.update(() => s.ppl = s.ppl > 1 ? s.ppl - 1 : 1),
                      child: const Text('−', style: TextStyle(fontSize: 20)),
                    ),
                    const SizedBox(width: 16),
                    Text(
                      '${s.ppl}명',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(width: 16),
                    SquareBtn(
                      label: '늘리기',
                      size: 44,
                      onTap: () => s.update(() => s.ppl++),
                      child: const Text('+', style: TextStyle(fontSize: 20)),
                    ),
                  ],
                ),
              ),
              Field(
                '학교급',
                ChoiceGroup(
                  options: const ['중학생', '고등학생'],
                  isOn: (v) => s.lv == v,
                  onTap: (v) => s.update(() => s.lv = v),
                ),
              ),
              Field(
                '보호자 동행',
                ChoiceGroup(
                  options: const ['예', '아니오'],
                  isOn: (v) => s.esc == v,
                  onTap: (v) => s.update(() => s.esc = v),
                ),
              ),
              Field(
                '동의서 준비',
                ChoiceGroup(
                  options: const ['준비 가능', '어려움'],
                  isOn: (v) => s.doc == v,
                  onTap: (v) => s.update(() => s.doc = v),
                ),
              ),
              Field(
                '1인 예산 (원)',
                TextIn(
                  value: s.bud,
                  keyboard: TextInputType.number,
                  hint: '비우면 예산 제한 없음',
                  onChanged: (v) => s.bud = v,
                ),
              ),
              Field(
                '희망 시설',
                ChoiceGroup(
                  options: const ['수영장', '취사', '바비큐', '노래방'],
                  isOn: s.fac.contains,
                  onTap: (v) => s.update(
                    () => s.fac.contains(v) ? s.fac.remove(v) : s.fac.add(v),
                  ),
                ),
              ),
            ],
          ),
        ),
        Btn(
          '숙소 검색하기',
          onTap: () {
            s.update(() {
              s.searched = true;
              s.pplSet = true;
              s.shown = 20;
            });
            go(context, 'results');
          },
        ),
        const Disclaimer(),
      ],
    );
  }
}

class ResultsScreen extends StatelessWidget {
  const ResultsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    if (!s.searched) {
      return AppPage(
        top: const TopBar('검색 결과', back: 'search'),
        bottom: const RoleTabs('u', 'search'),
        children: [
          EmptyState(
            '아직 검색하지 않았어요',
            msg: '조건을 입력하고 검색해 보세요.',
            topPad: 44,
            action: Btn('조건 입력하기', onTap: () => go(context, 'search')),
          ),
        ],
      );
    }
    final list = s.filtered;
    return AppPage(
      top: TopBar('검색 결과 ${list.length}곳', back: 'search'),
      bottom: const RoleTabs('u', 'search'),
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            ChoiceChipX('${s.loc == '전체' ? '강릉시 전체' : s.loc} · ${s.ppl}명'),
            if (s.kind != '전체') ChoiceChipX(s.kind),
            ChoiceChipX(s.lv),
            if (s.bud.isNotEmpty) ChoiceChipX('1인 ${s.bud}원 이하'),
          ],
        ),
        TwoBtns(
          Btn('조건 수정', secondary: true, onTap: () => goBack(context, 'search')),
          Btn(
            '필터 ${s.filterOpen ? '닫기' : '열기'}',
            secondary: true,
            onTap: () => s.update(() => s.filterOpen = !s.filterOpen),
          ),
          rightFlex: 1,
        ),
        if (s.filterOpen)
          CardBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('판정', style: TextStyle(fontWeight: FontWeight.w700)),
                for (final v in V.values)
                  CheckLine(
                    v.label,
                    value: s.filter.contains(v),
                    onChanged: (on) => s.update(
                      () => on ? s.filter.add(v) : s.filter.remove(v),
                    ),
                  ),
              ],
            ),
          ),
        if (list.isEmpty)
          EmptyState(
            '조건에 맞는 숙소가 없어요',
            msg: '지역·유형·예산이나 판정 필터를 넓혀 보세요.',
            topPad: 30,
            action: Btn(
              '필터 초기화',
              onTap: () => s.update(() {
                s.filter = [...V.values];
                s.loc = '전체';
                s.kind = '전체';
                s.bud = '';
              }),
            ),
          )
        else ...[
          for (final x in list.take(s.shown)) StayRow(x),
          if (list.length > s.shown)
            Btn(
              '더 보기',
              secondary: true,
              onTap: () => s.update(() => s.shown += 20),
            ),
        ],
        if (list.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '판정 기준: 운영자 확인 정보 · 공공데이터 영업상태 · 검색 조건(${s.lv}, 보호자 동행 ${s.esc})',
              style: TextStyle(color: p.mu, fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ),
      ],
    );
  }
}
