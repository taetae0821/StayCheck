import 'package:flutter/material.dart';

import '../data.dart';
import '../theme.dart';
import 'ui.dart';

/// 아이콘 + 짧은 글 (위치 핀 등)
class IconText extends StatelessWidget {
  final IconData icon;
  final String text;
  final double size;
  const IconText(this.icon, this.text, {super.key, this.size = 13});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: size + 1, color: p.mu),
        const SizedBox(width: 3),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: p.mu, fontSize: size),
          ),
        ),
      ],
    );
  }
}

/// 아이콘이 붙은 글자 버튼 ("↻ 질문 다시 고르기")
class LinkBtn extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  const LinkBtn(this.label, {super.key, this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return TextButton.icon(
      onPressed: onTap,
      icon: icon == null ? null : Icon(icon, size: 16, color: p.mu),
      label: Text(
        label,
        style: TextStyle(
          color: p.mu,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// 회색 트랙 위 흰 선택 칸 (통신사 고르기)
class Segmented extends StatelessWidget {
  final List<String> options;
  final String value;
  final ValueChanged<String> onChanged;
  const Segmented({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.dark ? p.bd : p.mu.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (final o in options)
            Expanded(
              child: Semantics(
                button: true,
                selected: o == value,
                child: GestureDetector(
                  onTap: () => onChanged(o),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: o == value ? p.card : Colors.transparent,
                      borderRadius: BorderRadius.circular(9),
                      boxShadow: o == value
                          ? const [
                              BoxShadow(
                                color: Color(0x14000000),
                                blurRadius: 4,
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      o,
                      style: TextStyle(
                        fontSize: 13,
                        color: o == value ? p.tx : p.mu,
                        fontWeight: o == value
                            ? FontWeight.w800
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 연한 초록 바탕의 AI 요약 상자
class AiNote extends StatelessWidget {
  final String title, body;
  const AiNote(this.title, this.body, {super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        // 옅은 라임 면만으로 강조: 테두리는 없앤다.
        color: p.dark ? p.grad0 : p.ac.withValues(alpha: .28),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: deep,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(Icons.auto_awesome, size: 16, color: p.ac),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: p.dark ? p.ac : leaf,
                  ),
                ),
                const SizedBox(height: 2),
                Text(body, style: const TextStyle(fontSize: 13.5, height: 1.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 짙은 배너 + 라임 체크 ("운영자가 승인했어요")
class DarkBanner extends StatelessWidget {
  final String title, body;
  final IconData icon;
  const DarkBanner(this.title, this.body, {super.key, this.icon = Icons.check});

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(vertical: 8),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: deep,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: context.pal.ac,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 20, color: deep),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
              Text(
                body,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: .75),
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// 작은 소제목 ("AI가 만든 문의 글", "통신사")
class Label extends StatelessWidget {
  final String text;
  final EdgeInsets margin;
  const Label(
    this.text, {
    super.key,
    this.margin = const EdgeInsets.only(top: 18, bottom: 8),
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: margin,
    child: Text(
      text,
      style: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: context.pal.mu,
      ),
    ),
  );
}

/// 숙소 사진: 직접 넣은 사진(assets/photos) → 관광공사 사진
/// → 시연용 AI 생성 이미지(유형별, 'AI 생성 이미지' 표시) → '사진 준비 중'.
class StayPhoto extends StatelessWidget {
  final Stay stay;
  final String? url;
  final int k;
  const StayPhoto(this.stay, {super.key, this.url, this.k = 0});

  @override
  Widget build(BuildContext context) {
    final ai = stay.aiPhoto;
    final fallback = ai == null
        ? NoPhoto(stay)
        : AiImage(ai, label: '${stay.n} 예시 이미지');
    final u = url ?? stay.assetPhotos.firstOrNull ?? stay.image;
    if (u == null || u.isEmpty) return fallback;
    if (u.startsWith('assets/')) {
      return Image.asset(
        u,
        fit: BoxFit.cover,
        semanticLabel: '${stay.n} 사진',
        errorBuilder: (_, _, _) => fallback,
      );
    }
    return Image.network(
      u,
      fit: BoxFit.cover,
      semanticLabel: '${stay.n} 사진',
      errorBuilder: (_, _, _) => fallback,
      loadingBuilder: (_, child, prog) => prog == null
          ? child
          : Stack(
              fit: StackFit.expand,
              children: [
                NoPhoto(stay),
                const Center(
                  child: SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ],
            ),
    );
  }
}

/// AI로 만든 예시 이미지: 실제 숙소 사진이 아니라는 'AI 생성 이미지' 표시를 늘 붙인다.
class AiImage extends StatelessWidget {
  final String asset;
  final String label;
  const AiImage(this.asset, {super.key, required this.label});

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$label (AI 생성 이미지, 실제 숙소 사진 아님)',
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(asset, fit: BoxFit.cover, excludeFromSemantics: true),
        Positioned(
          right: 6,
          bottom: 6,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: const Color(0x99111111),
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Text(
              'AI 생성 이미지',
              style: TextStyle(
                color: Colors.white,
                fontSize: 9,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// 사진이 없을 때: 숙소 유형 아이콘 + '사진 준비 중'.
class NoPhoto extends StatelessWidget {
  final Stay stay;
  final bool compact;
  const NoPhoto(this.stay, {super.key, this.compact = false});

  static IconData iconOf(String type) => switch (type) {
    '호텔' || '리조트' => Icons.apartment_rounded,
    '펜션' || '풀빌라' => Icons.cottage_rounded,
    '게스트하우스' => Icons.night_shelter_rounded,
    _ => Icons.hotel_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Semantics(
      label: '${stay.n} 사진 없음',
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [p.grad0, p.bd],
          ),
        ),
        // 목록 썸네일처럼 작은 칸에서는 아이콘만 보여 준다.
        child: LayoutBuilder(
          builder: (_, c) {
            final small = compact || c.maxHeight < 110 || c.maxWidth < 110;
            final icon = Icon(
              iconOf(stay.type),
              size: small ? (c.biggest.shortestSide * .36).clamp(14, 26) : 40,
              color: p.mu.withValues(alpha: .7),
            );
            if (small) return Center(child: icon);
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  icon,
                  const SizedBox(height: 6),
                  Text(
                    '사진 준비 중',
                    style: TextStyle(
                      color: p.mu,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// 흰 카드 안에 구분선으로 나뉜 줄들 (체크 목록, 키-값 목록)
class GroupCard extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsets margin;
  const GroupCard({
    super.key,
    required this.children,
    this.margin = const EdgeInsets.symmetric(vertical: 8),
  });

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.bd),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0)
                Divider(
                  height: 1,
                  thickness: 1,
                  color: p.bd,
                  indent: 14,
                  endIndent: 14,
                ),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// 판정 배지 (사진 위 흰 바탕 "✓ 확인 완료")
class PhotoBadge extends StatelessWidget {
  final V v;
  const PhotoBadge(this.v, {super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: p.dark ? const Color(0xE60F1214) : Colors.white,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            v == V.ok ? Icons.check : Icons.info_outline,
            size: 13,
            color: v.color(p),
          ),
          const SizedBox(width: 3),
          Text(
            v.label,
            style: TextStyle(
              color: v.color(p),
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
