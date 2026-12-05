import 'package:flutter/material.dart';

import '../state.dart';
import '../widgets/stay_row.dart';
import '../widgets/ui.dart';

/// 인기 숙소 TOP 10: 예약 수 + 찜 수가 많은 순.
class PopularScreen extends StatelessWidget {
  const PopularScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final top = s.top10;
    return AppPage(
      top: const TopBar('인기 숙소 TOP 10'),
      bottom: const RoleTabs('u', 'popular', calm: true),
      children: [
        Muted('학생들의 예약 수와 찜 수를 더한 순위예요', size: 13),
        const SizedBox(height: 8),
        for (var i = 0; i < top.length; i++)
          StayRow(
            top[i],
            rank: i + 1,
            note: '예약 ${s.bookCount(top[i])} · 찜 ${s.favCount(top[i])}',
          ),
        const Disclaimer(),
      ],
    );
  }
}
