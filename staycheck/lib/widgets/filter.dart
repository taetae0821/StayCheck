import 'package:flutter/material.dart';

import '../data.dart';
import '../state.dart';
import '../screens/home.dart' show stayTypes;
import 'ui.dart';

/// 1인 1박 예산 구간: 손잡이 두 개로 최소·최대를 정한다.
/// 오른쪽 끝까지 밀면 상한 없음.
class BudgetSlider extends StatelessWidget {
  const BudgetSlider({super.key});

  static String label(int v) =>
      v >= AppState.budMax ? '${won(AppState.budMax)}원+' : '${won(v)}원';

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    const max = AppState.budMax, step = AppState.budStep;
    final big = TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w800,
      letterSpacing: -.4,
      color: p.tx,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 4,
            activeTrackColor: p.pr,
            inactiveTrackColor: p.mu.withValues(alpha: .15),
            thumbColor: p.card,
            overlayColor: p.pr.withValues(alpha: .08),
            rangeThumbShape: const RoundRangeSliderThumbShape(
              enabledThumbRadius: 11,
              elevation: 2,
            ),
            rangeTrackShape: const RoundedRectRangeSliderTrackShape(),
            showValueIndicator: ShowValueIndicator.never,
          ),
          child: RangeSlider(
            min: 0,
            max: max.toDouble(),
            divisions: max ~/ step,
            values: RangeValues(s.budLo.toDouble(), s.budHi.toDouble()),
            semanticFormatterCallback: (v) => label(v.round()),
            onChanged: (r) => s.update(() {
              s.budLo = r.start.round();
              s.budHi = r.end.round();
            }),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Text(label(s.budLo), style: big),
              const Spacer(),
              Text(label(s.budHi), style: big),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Muted('1인 1박 기준 · ${s.ppl}명이 나눠 낼 때', size: 12),
        ),
      ],
    );
  }
}

/// 두 줄로 놓는 체크박스 목록 (여러 개 선택)
class CheckGrid extends StatelessWidget {
  final List<String> options;
  final bool Function(String) isOn;
  final void Function(String) onTap;
  const CheckGrid({
    super.key,
    required this.options,
    required this.isOn,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) => Wrap(
      children: [
        for (final o in options)
          SizedBox(
            width: c.maxWidth / 2,
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => onTap(o),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    SizedBox.square(
                      dimension: 22,
                      child: Checkbox(
                        value: isOn(o),
                        onChanged: (_) => onTap(o),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        o,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// 검색 결과 오른쪽에서 열리는 필터 패널.
/// 위: 제목·결과 수·초기화·닫기 → 고른 필터 칩 → 항목별 접고 펴는 구역 → 결과 보기 버튼.
class FilterDrawer extends StatefulWidget {
  const FilterDrawer({super.key});

  @override
  State<FilterDrawer> createState() => _FilterDrawerState();
}

class _FilterDrawerState extends State<FilterDrawer> {
  String open = '내 조건';

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    final n = s.filtered.length;
    void toggle(Set<String> set, String v) =>
        s.update(() => set.contains(v) ? set.remove(v) : set.add(v));

    // 고른 필터 칩: 누르면 그 필터만 지운다
    final chips = <(String, VoidCallback)>[
      if (s.filter.length < V.values.length)
        for (final v in s.filter)
          (v.label, () => s.update(() => s.filter.remove(v))),
      for (final l in s.locs) (l, () => toggle(s.locs, l)),
      for (final k in s.kinds) (k, () => toggle(s.kinds, k)),
      if (s.budSet)
        (
          '${BudgetSlider.label(s.budLo)} ~ ${BudgetSlider.label(s.budHi)}',
          () => s.update(() {
            s.budLo = 0;
            s.budHi = AppState.budMax;
          }),
        ),
    ];

    String summary(Iterable<String> picked) =>
        picked.isEmpty ? '전체' : picked.join(', ');

    final sections = <(String, String, Widget)>[
      (
        '내 조건',
        '${s.ppl}명 · ${s.lv} · 보호자 동행 ${s.esc}',
        const _MyConditions(),
      ),
      (
        '판정',
        s.filter.length == V.values.length
            ? '전체'
            : summary(s.filter.map((v) => v.label)),
        CheckGrid(
          options: [for (final v in V.values) v.label],
          isOn: (l) => s.filter.any((v) => v.label == l),
          onTap: (l) {
            final v = V.values.firstWhere((v) => v.label == l);
            s.update(
              () => s.filter.contains(v) ? s.filter.remove(v) : s.filter.add(v),
            );
          },
        ),
      ),
      (
        '지역',
        summary(s.locs),
        CheckGrid(
          options: s.dongs.where((d) => d != '전체').toList(),
          isOn: s.locs.contains,
          onTap: (v) => toggle(s.locs, v),
        ),
      ),
      (
        '숙소 유형',
        summary(s.kinds),
        CheckGrid(
          options: stayTypes.where((t) => t != '전체').toList(),
          isOn: s.kinds.contains,
          onTap: (v) => toggle(s.kinds, v),
        ),
      ),
      (
        '1인 예산',
        s.budSet
            ? '${BudgetSlider.label(s.budLo)} ~ ${BudgetSlider.label(s.budHi)}'
            : '전체',
        const BudgetSlider(),
      ),
    ];

    return Drawer(
      width: MediaQuery.sizeOf(context).width * .86,
      backgroundColor: p.card,
      shape: const RoundedRectangleBorder(),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 제목 · 결과 수 · 초기화 · 닫기
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 8),
              child: Row(
                children: [
                  const Text(
                    '필터',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.4,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Muted('$n곳', size: 13),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: s.filterCount == 0 ? null : s.resetFilters,
                    icon: const Icon(Icons.refresh, size: 17),
                    label: const Text('초기화'),
                    style: TextButton.styleFrom(
                      foregroundColor: p.tx,
                      textStyle: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: '닫기',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close, color: p.tx),
                  ),
                ],
              ),
            ),
            // 고른 필터
            if (chips.isNotEmpty)
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  children: [
                    for (final (label, remove) in chips)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: _PickedChip(label, onRemove: remove),
                      ),
                  ],
                ),
              ),
            // 항목별 구역
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 12),
                children: [
                  for (final (title, sum, body) in sections)
                    _Section(
                      title: title,
                      summary: sum,
                      expanded: open == title,
                      onTap: () =>
                          setState(() => open = open == title ? '' : title),
                      child: body,
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Btn(
                n == 0 ? '조건에 맞는 숙소가 없어요' : '$n곳 보기',
                margin: EdgeInsets.zero,
                onTap: n == 0 ? null : () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 판정에 쓰는 내 조건: 인원·학교급·보호자 동행·동의서 준비·희망 시설
class _MyConditions extends StatelessWidget {
  const _MyConditions();

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    Widget item(String title, Widget child) => Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        item(
          '인원',
          Row(
            children: [
              SquareBtn(
                label: '줄이기',
                size: 36,
                onTap: () => s.update(() => s.ppl = s.ppl > 1 ? s.ppl - 1 : 1),
                child: const Icon(Icons.remove, size: 18),
              ),
              const SizedBox(width: 16),
              Text(
                '${s.ppl}명',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 16),
              SquareBtn(
                label: '늘리기',
                size: 36,
                onTap: () => s.update(() => s.ppl++),
                child: const Icon(Icons.add, size: 18),
              ),
            ],
          ),
        ),
        item(
          '학교급',
          ChoiceGroup(
            options: const ['중학생', '고등학생'],
            isOn: (v) => s.lv == v,
            onTap: (v) => s.update(() => s.lv = v),
          ),
        ),
        item(
          '보호자 동행',
          ChoiceGroup(
            options: const ['예', '아니오'],
            isOn: (v) => s.esc == v,
            onTap: (v) => s.update(() => s.esc = v),
          ),
        ),
        item(
          '동의서 준비',
          ChoiceGroup(
            options: const ['준비 가능', '어려움'],
            isOn: (v) => s.doc == v,
            onTap: (v) => s.update(() => s.doc = v),
          ),
        ),
        item(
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
    );
  }
}

/// 고른 필터 칩 (× 로 지우기)
class _PickedChip extends StatelessWidget {
  final String label;
  final VoidCallback onRemove;
  const _PickedChip(this.label, {required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Semantics(
      button: true,
      label: '$label 필터 지우기',
      excludeSemantics: true,
      child: Material(
        color: p.pr,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onRemove,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 10, 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: p.onpr,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.close, size: 15, color: p.onpr),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 접고 펴는 필터 구역: 제목 · 고른 값 요약 · 화살표, 펼치면 옅은 면 위에 선택지.
class _Section extends StatelessWidget {
  final String title, summary;
  final bool expanded;
  final VoidCallback onTap;
  final Widget child;
  const _Section({
    required this.title,
    required this.summary,
    required this.expanded,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
            child: Row(
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    summary == '전체' ? '' : summary,
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: p.mu),
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  expanded
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down,
                  color: expanded ? p.tx : p.mu,
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: expanded
              ? Container(
                  color: p.bg,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: child,
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}
