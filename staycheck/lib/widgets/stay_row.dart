import 'package:flutter/material.dart';

import '../data.dart';
import '../nav.dart';
import '../state.dart';
import 'kit.dart';
import 'ui.dart';

/// 숙소 목록 한 줄: 사진 · 이름 · 판정 · 위치 · 조건 · 요금.
class StayRow extends StatelessWidget {
  final Stay stay;

  /// 인기 순위 (사진 왼쪽 위 배지)와 위치 아래 한 줄 메모 (예: 예약·찜 수)
  final int? rank;
  final String? note;
  const StayRow(this.stay, {super.key, this.rank, this.note});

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
        // 줄 사이는 구분선 없이 여백으로만 나눈다.
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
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
                      if (rank != null)
                        Positioned(
                          left: 0,
                          top: 0,
                          child: Container(
                            width: 30,
                            height: 30,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: rank! <= 3 ? p.ac : p.pr,
                              borderRadius: const BorderRadius.only(
                                bottomRight: Radius.circular(10),
                              ),
                            ),
                            child: Text(
                              '$rank',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: rank! <= 3 ? p.tx : p.onpr,
                              ),
                            ),
                          ),
                        ),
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
                    if (note != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        note!,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: p.tx,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            children: [for (final t in tags) _Tag(t)],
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
