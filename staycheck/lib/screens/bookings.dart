import 'package:flutter/material.dart';

import '../data.dart';
import '../nav.dart';
import '../state.dart';
import '../widgets/ui.dart';

/// 예약 한 건 카드.
/// 회원에게는 어느 숙소·언제인지, 운영자에게는 언제 누가 몇 명 오는지를 보여 준다.
class ReservationCard extends StatelessWidget {
  final Reservation r;
  final bool forOperator;
  const ReservationCard(this.r, {super.key, this.forOperator = false});

  @override
  Widget build(BuildContext context) {
    final past = r.isPast(DateTime.now());
    return Opacity(
      opacity: past ? .6 : 1,
      child: CardBox(
        margin: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    forOperator ? dayLabel(r.checkIn) : r.stayName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                past ? const VPill(V.pe, '이용 완료') : const VPill(V.ok, '예약 확정'),
              ],
            ),
            const SizedBox(height: 6),
            KVTable([
              ('일정', r.dates),
              ('객실', r.room),
              ('인원', '${r.people}명'),
              if (forOperator) ('투숙객', r.guests.join(', ')),
              ('결제', '${won(r.price)}원'),
            ], keyWidth: 56),
          ],
        ),
      ),
    );
  }
}

/// 회원: 내 예약
class MyBookingsScreen extends StatelessWidget {
  const MyBookingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final today = DateTime.now();
    final list = s.myReservations;
    final next = list.where((r) => !r.isPast(today)).toList();
    final past = list.where((r) => r.isPast(today)).toList().reversed;
    return AppPage(
      top: const TopBar('내 예약', back: 'login'),
      bottom: const RoleTabs('u', 'login'),
      children: [
        if (list.isEmpty)
          EmptyState(
            '아직 예약이 없어요',
            msg: '숙소를 고르고 보호자 동의와 결제를 마치면 여기에 나와요.',
            action: Btn('숙소 찾기', onTap: () => go(context, 'search')),
          ),
        if (next.isNotEmpty) ...[
          H2('다가오는 예약 ${next.length}건'),
          for (final r in next) ReservationCard(r),
        ],
        if (past.isNotEmpty) ...[
          const H2('지난 예약'),
          for (final r in past) ReservationCard(r),
        ],
      ],
    );
  }
}

/// 운영자: 숙소 한 곳의 예약 (날짜 순, 지난 예약은 아래)
class StayBookings extends StatelessWidget {
  final String stayName;
  const StayBookings(this.stayName, {super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final today = DateTime.now();
    final list = s.reservationsFor(stayName);
    if (list.isEmpty) return const EmptyState('아직 예약이 없어요');
    final next = list.where((r) => !r.isPast(today)).toList();
    final past = list.where((r) => r.isPast(today)).toList().reversed;
    final guests = next.fold(0, (a, r) => a + r.people);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Muted('다가오는 예약 ${next.length}건 · 손님 $guests명'),
        for (final r in next) ReservationCard(r, forOperator: true),
        if (past.isNotEmpty) ...[
          const H2('지난 예약'),
          for (final r in past) ReservationCard(r, forOperator: true),
        ],
      ],
    );
  }
}
