import 'package:flutter/material.dart';

import '../data.dart';
import '../nav.dart';
import '../state.dart';
import 'art.dart';
import 'ui.dart';

/// 숙소 목록 한 줄 (목업 sr()).
class StayRow extends StatelessWidget {
  final Stay stay;
  const StayRow(this.stay, {super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final s = context.s;
    final r0 = rooms[stay.id]![0];
    return Opacity(
      opacity: stay.v == V.no ? .7 : 1,
      child: CardBox(
        margin: const EdgeInsets.symmetric(vertical: 10),
        padding: const EdgeInsets.all(10),
        onTap: () {
          s.update(() => s.cur = stay.id);
          go(context, 'detail');
        },
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 92,
                height: 96,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      RoomArt(r0),
                      Positioned(
                        left: 6,
                        top: 6,
                        child: HeartBtn(stay.id, size: 26),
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
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        VPill(stay.v),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Muted(loc[stay.id]!),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        for (final t in stay.f.split(' · '))
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7),
                            decoration: BoxDecoration(
                              color: p.bg,
                              border: Border.all(color: p.bd),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              t,
                              style: TextStyle(fontSize: 11, color: p.mu),
                            ),
                          ),
                      ],
                    ),
                    const Spacer(),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '1박 ',
                              style: TextStyle(fontSize: 13, color: p.mu),
                            ),
                            TextSpan(
                              text: '${stay.p}원',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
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
