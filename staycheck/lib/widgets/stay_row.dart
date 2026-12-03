import 'package:flutter/material.dart';

import '../data.dart';
import '../nav.dart';
import '../state.dart';
import 'kit.dart';
import 'ui.dart';

/// 숙소 목록 한 줄: 사진 · 이름 · 판정 · 위치 · 태그 · 요금.
class StayRow extends StatelessWidget {
  final Stay stay;
  const StayRow(this.stay, {super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final s = context.s;
    return Opacity(
      opacity: stay.v == V.no ? .7 : 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          s.update(() => s.cur = stay.id);
          go(context, 'detail');
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: p.bd)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 76,
                height: 76,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      StayPhoto(stay),
                      Positioned(
                        left: 4,
                        top: 4,
                        child: HeartBtn(stay.id, size: 24),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            stay.n,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        VPill(stay.v),
                      ],
                    ),
                    const SizedBox(height: 2),
                    IconText(Icons.place_outlined, stay.loc, size: 12),
                    const SizedBox(height: 5),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            children: [
                              // 운영자가 연결된 숙소만 앱으로 예약할 수 있다
                              if (s.bookable(stay))
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: p.ok.withValues(alpha: .12),
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: Text(
                                    '앱 예약',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: p.ok,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              for (final t in stay.f.split(' · '))
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: p.mu.withValues(alpha: .08),
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: Text(
                                    t,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: p.mu,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: '1박 ',
                                style: TextStyle(fontSize: 11, color: p.mu),
                              ),
                              TextSpan(
                                text: '${stay.p}원',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
