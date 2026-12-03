import 'package:flutter/material.dart';

import '../data.dart';
import '../nav.dart';
import '../state.dart';
import 'kit.dart';
import 'ui.dart';

/// 숙소 목록 한 줄: 사진 · 이름 · 판정 · 위치 · 조건 · 요금.
class StayRow extends StatelessWidget {
  final Stay stay;
  const StayRow(this.stay, {super.key});

  static const _radius = 12.0; // 썸네일·행 탭 영역
  static const _maxTags = 2;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final s = context.s;
    final tags = stay.f
        .split(' · ')
        .where((t) => t.trim().isNotEmpty)
        .take(_maxTags)
        .toList();

    return Opacity(
      opacity: stay.v == V.no ? .75 : 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(_radius),
        onTap: () {
          s.update(() => s.cur = stay.id);
          go(context, 'detail');
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: p.bd)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 96,
                height: 96,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(_radius),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      StayPhoto(stay),
                      Positioned(
                        right: 6,
                        top: 6,
                        child: HeartBtn(stay.id, size: 28),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            stay.n,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15.5,
                              letterSpacing: -.3,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        VPill(stay.v),
                      ],
                    ),
                    const SizedBox(height: 4),
                    IconText(Icons.place_outlined, stay.loc, size: 12.5),
                    const SizedBox(height: 8),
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
                              for (final t in tags) _Tag(t),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: '1박 ',
                                style: TextStyle(fontSize: 11.5, color: p.mu),
                              ),
                              TextSpan(
                                text: '${stay.p}원',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                  letterSpacing: -.3,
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

class _Tag extends StatelessWidget {
  final String text;
  const _Tag(this.text);

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: p.mu.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(text, style: TextStyle(fontSize: 11, color: p.mu)),
    );
  }
}
