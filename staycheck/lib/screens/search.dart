import 'package:flutter/material.dart';

import '../nav.dart';
import '../state.dart';
import '../widgets/filter.dart';
import '../widgets/kit.dart' show Label;
import '../widgets/stay_row.dart';
import 'home.dart' show stayTypes;
import '../widgets/ui.dart';

/// 숙소 검색: 검색어만 입력한다. 조건·필터는 검색 결과 화면의 필터 패널에서 고른다.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final c = TextEditingController(text: context.s.query);

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  void _run(String q) {
    final s = context.s;
    s.update(() {
      s.query = q.trim();
      s.searched = true;
      s.pplSet = true;
      s.shown = 20;
    });
    go(context, 'results');
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    Widget chips(List<String> options) => Wrap(
      spacing: 6,
      runSpacing: 8,
      children: [
        for (final o in options)
          ActionChip(
            label: Text(o),
            onPressed: () {
              c.text = o;
              _run(o);
            },
            backgroundColor: p.mu.withValues(alpha: .08),
            side: BorderSide.none,
            shape: const StadiumBorder(),
            labelStyle: TextStyle(color: p.tx, fontSize: 13.5),
          ),
      ],
    );
    return AppPage(
      top: const TopBar('숙소 검색', back: 'home'),
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
      children: [
        TextField(
          controller: c,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onSubmitted: _run,
          onChanged: (_) => setState(() {}),
          style: TextStyle(color: p.tx, fontSize: 16),
          decoration: InputDecoration(
            hintText: '숙소 이름, 동네, 유형으로 검색',
            prefixIcon: Icon(Icons.search, color: p.tx),
            suffixIcon: c.text.isEmpty
                ? null
                : IconButton(
                    tooltip: '지우기',
                    icon: Icon(Icons.cancel, size: 20, color: p.mu),
                    onPressed: () => setState(c.clear),
                  ),
            fillColor: p.mu.withValues(alpha: .08),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: p.tx, width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Btn('검색', onTap: () => _run(c.text)),
        const SizedBox(height: 20),
        Label('동네로 찾기', margin: const EdgeInsets.only(bottom: 10)),
        chips(s.dongs.where((d) => d != '전체').toList()),
        const SizedBox(height: 24),
        Label('유형으로 찾기', margin: const EdgeInsets.only(bottom: 10)),
        chips(stayTypes.where((t) => t != '전체').toList()),
        const SizedBox(height: 28),
        Center(
          child: TextButton(
            onPressed: () {
              c.clear();
              _run('');
            },
            child: Text(
              '전체 숙소 ${s.listed.length}곳 보기',
              style: TextStyle(
                color: p.tx,
                fontWeight: FontWeight.w700,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ),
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
        bottom: const RoleTabs('u', 'home', calm: true),
        children: [
          EmptyState(
            '아직 검색하지 않았어요',
            msg: '조건을 입력하고 검색해 보세요.',
            topPad: 44,
            action: Btn('검색하기', onTap: () => go(context, 'search')),
          ),
        ],
      );
    }
    final list = s.filtered;
    final n = s.filterCount;
    return AppPage(
      top: TopBar('검색 결과 ${list.length}곳', back: 'search'),
      bottom: const RoleTabs('u', 'home', calm: true),
      endDrawer: const FilterDrawer(),
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            if (s.query.isNotEmpty) ChoiceChipX('"${s.query}"'),
            ChoiceChipX(
              '${s.locs.isEmpty ? '강릉시 전체' : s.locs.join(', ')} · ${s.ppl}명',
            ),
            for (final k in s.kinds) ChoiceChipX(k),
            ChoiceChipX(s.lv),
            if (s.budSet)
              ChoiceChipX(
                '1인 ${BudgetSlider.label(s.budLo)} ~ ${BudgetSlider.label(s.budHi)}',
              ),
          ],
        ),
        // 필터 버튼은 오른쪽 패널을 연다 (Scaffold 아래에서 찾아야 해서 Builder)
        Builder(
          builder: (ctx) => TwoBtns(
            Btn(
              '다시 검색',
              icon: Icons.search,
              secondary: true,
              onTap: () => goBack(context, 'search'),
            ),
            Btn(
              n == 0 ? '필터' : '필터 $n',
              icon: Icons.tune,
              secondary: true,
              onTap: () => Scaffold.of(ctx).openEndDrawer(),
            ),
            rightFlex: 1,
          ),
        ),
        if (list.isEmpty)
          EmptyState(
            '조건에 맞는 숙소가 없어요',
            msg: '검색어를 바꾸거나 필터를 넓혀 보세요.',
            topPad: 30,
            action: Btn('필터 초기화', onTap: s.resetFilters),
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
