import 'package:flutter/material.dart';

import '../data.dart';
import '../nav.dart';
import '../state.dart';
import '../widgets/kit.dart';
import '../widgets/ui.dart';

class DetailScreen extends StatelessWidget {
  const DetailScreen({super.key});

  static const _vt = {
    V.ok: '확인 조건을 모두 통과했어요',
    V.co: '조건을 지키면 입실할 수 있어요',
    V.pe: '숙소에 추가 확인이 필요해요',
    V.no: '이 조건으로는 이용할 수 없어요',
  };

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    final st = s.stay, r = s.room;
    final can = s.canBook;
    final inApp = s.bookable(st);
    final pol = st.policy;

    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Gallery(stay: st),
                  Transform.translate(
                    offset: const Offset(0, -20),
                    child: Container(
                      decoration: BoxDecoration(
                        color: p.bg,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(22),
                        ),
                      ),
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Text(
                                  st.n,
                                  style: const TextStyle(
                                    fontSize: 23,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -.6,
                                  ),
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Muted(
                                    st.priceEstimated ? '1박 · 예상' : '1박',
                                    size: 11,
                                  ),
                                  Text(
                                    '${s.price}원~',
                                    style: const TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          IconText(
                            Icons.place_outlined,
                            '${st.loc} · ${st.f}',
                            size: 12,
                          ),
                          _VerdictCard(st: st, sub: _vt[st.v]!),
                          if (!inApp)
                            Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: InfoBox(
                                color: p.pe,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      '이 숙소는 저희 앱으로 예약할 수 없습니다',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      st.tel.isEmpty
                                          ? '숙소 운영자가 StayCheck에 가입하지 않아 동의서 확인과 결제를 앱에서 할 수 없어요. 숙소에 직접 문의해 주세요.'
                                          : '숙소 운영자가 StayCheck에 가입하지 않아 동의서 확인과 결제를 앱에서 할 수 없어요. 숙소에 직접 문의해 주세요 (${st.tel}).',
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          _ScoreCard(st: st),
                          AiNote(
                            'AI 요약',
                            pol?.summary ??
                                '공공데이터 기준 영업 중인 ${st.kind}예요'
                                    '${st.licensed.isEmpty ? '' : ' (인허가 ${st.licensed.replaceAll('-', '.')})'}. '
                                    '청소년 숙박 정책은 아직 등록되지 않았어요. AI 문의로 숙소에 먼저 확인해 보세요.',
                          ),
                          const H2('객실 선택'),
                          for (var i = 0; i < st.rooms.length; i++)
                            _RoomOption(index: i),
                          const H2('객실 정보'),
                          KVTable([
                            ('객실', r.n),
                            ('면적', r.z),
                            ('침구', r.bd),
                            ('인원', '기준 ${r.b}명 · 최대 ${r.m}명'),
                            ('시설', r.am),
                            ('입·퇴실', '15:00 / 11:00'),
                          ]),
                          if (s.roomsNeeded == null)
                            InfoBox.text(
                              pol?.splitRooms == false
                                  ? '한 객실 최대 ${r.m}명이고, 이 숙소는 객실을 나눠도 단체 투숙을 받지 않아요. 인원을 줄여 주세요.'
                                  : '선택한 객실은 최대 ${r.m}명까지예요. 인원을 줄이거나 숙소에 객실 분리 투숙이 되는지 문의해 주세요.',
                              color: p.no,
                            )
                          else if (s.roomsNeeded! > 1)
                            InfoBox.text(
                              '${s.ppl}명이라 객실 ${s.roomsNeeded}개로 나눠 묵어요 (객실당 최대 ${r.m}명). 요금은 객실 ${s.roomsNeeded}개 기준이에요.',
                            ),
                          if (pol != null && pol.requiredDocs.isNotEmpty) ...[
                            const H2('필요 서류'),
                            Text(
                              pol.requiredDocs.map((d) => '· $d').join('\n'),
                            ),
                          ],
                          const H2('공공데이터 정보'),
                          KVTable([
                            ('업태', st.kind),
                            ('영업상태', st.status),
                            if (st.licensed.isNotEmpty)
                              ('인허가일', st.licensed.replaceAll('-', '.')),
                            ('객실 수', '양실 ${st.western} · 한실 ${st.korean}'),
                            ('주소', st.addr),
                            if (st.tel.isNotEmpty) ('전화', st.tel),
                            if (st.modified.length >= 10)
                              (
                                '기준일',
                                st.modified
                                    .substring(0, 10)
                                    .replaceAll('-', '.'),
                              ),
                          ]),
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Muted(
                              st.source == 'csv'
                                  ? '출처: CSV · 행정안전부 숙박업 인허가 정보'
                                  : '출처: 공공데이터포털 한국관광공사 TourAPI (CSV에 없는 숙소)',
                              size: 11,
                            ),
                          ),
                          CardBox(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Muted('${r.n} · 1박'),
                                Text(
                                  '${s.price}원',
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Btn(
                                  '결제 전 확인하기',
                                  secondary: true,
                                  onTap: can
                                      ? () => go(context, 't-pay')
                                      : null,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          FixBar(
            children: [
              Expanded(
                child: Btn(
                  'AI 문의',
                  icon: Icons.auto_awesome,
                  secondary: true,
                  margin: EdgeInsets.zero,
                  onTap: () => go(context, 'inquiry'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: Btn(
                  inApp ? '동의서 링크 만들기' : '앱 예약 불가',
                  margin: EdgeInsets.zero,
                  onTap: can ? () => go(context, 't-req') : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 판정 카드: 큰 아이콘 + 4단계 막대 + 판정 사유
class _VerdictCard extends StatelessWidget {
  final Stay st;
  final String sub;
  const _VerdictCard({required this.st, required this.sub});

  static const _steps = [V.no, V.pe, V.co, V.ok];

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final v = st.v, vc = v.color(p);
    return CardBox(
      margin: const EdgeInsets.only(top: 16, bottom: 10),
      radius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(color: vc, shape: BoxShape.circle),
                child: Icon(switch (v) {
                  V.no => Icons.close,
                  V.ok => Icons.check,
                  _ => Icons.priority_high,
                }, color: p.dark ? p.bg : Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      v.label,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: vc,
                      ),
                    ),
                    Muted(sub, size: 12),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (var i = 0; i < 4; i++) ...[
                if (i > 0) const SizedBox(width: 4),
                Expanded(
                  child: Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: _steps[i]
                          .color(p)
                          .withValues(alpha: _steps[i] == v ? 1 : .28),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              for (final x in _steps)
                Expanded(
                  child: Text(
                    x.label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: x == v ? x.color(p) : p.mu,
                      fontWeight: x == v ? FontWeight.w800 : FontWeight.w400,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: p.mu.withValues(alpha: .08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '판정 사유  ',
                    style: TextStyle(color: p.ok, fontWeight: FontWeight.w800),
                  ),
                  TextSpan(text: st.r),
                ],
              ),
              style: const TextStyle(fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreCard extends StatelessWidget {
  final Stay st;
  const _ScoreCard({required this.st});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return CardBox(
      margin: EdgeInsets.zero,
      radius: 18,
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Expanded(
                child: Text(
                  '확인 점수',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              Text(
                '${st.s}',
                style: const TextStyle(
                  fontSize: 24,
                  height: 1,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Muted(' / 100', size: 12),
            ],
          ),
          const SizedBox(height: 8),
          for (final (k, n) in st.scores)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  SizedBox(
                    width: 72,
                    child: Text(k, style: TextStyle(fontSize: 12, color: p.mu)),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: n / 20,
                        minHeight: 7,
                        color: p.pr,
                        backgroundColor: p.mu.withValues(alpha: .12),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 28,
                    child: Text(
                      '$n',
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Muted(switch (st.policy?.source) {
              null => '영업상태·인원은 공공데이터, 나머지는 운영자 정책이 등록되면 채워져요',
              'survey' =>
                '영업상태는 공공데이터, 나머지는 숙소에 직접 문의한 조사 결과'
                    '${st.policy!.checked.isEmpty ? '' : '(확인일 ${st.policy!.checked})'} 기준이에요',
              _ => '영업상태·인원은 공공데이터, 나머지는 운영자 정책 기준이에요',
            }, size: 11),
          ),
        ],
      ),
    );
  }
}

class _RoomOption extends StatelessWidget {
  final int index;
  const _RoomOption({required this.index});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    final x = s.stay.rooms[index];
    final on = index == s.roomIdx;
    return CardBox(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(10),
      borderColor: on ? p.pr : null,
      onTap: () => s.update(() => s.roomSel[s.cur] = index),
      child: Row(
        children: [
          SizedBox(
            width: 84,
            height: 64,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: switch (roomAiPhoto(s.stay, index)) {
                null => NoPhoto(s.stay, compact: true),
                final ph => AiImage(ph, label: '${x.n} 예시 이미지'),
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(x.n, style: const TextStyle(fontWeight: FontWeight.w800)),
                Muted('${x.z} · 기준 ${x.b} · 최대 ${x.m}명', size: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${x.p}원',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    // 조건 검색으로 인원을 정했을 때만 인원 판단을 보여 준다.
                    if (s.party != null)
                      switch (x.roomsFor(s.party!, s.stay.policy)) {
                        null => const VPill(V.no, '인원 초과'),
                        1 => const VPill(V.ok, '인원 가능'),
                        final n => VPill(V.co, '객실 $n개 필요'),
                      },
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 사진 갤러리: 직접 넣은 사진 · 관광공사 사진 (없으면 AI 예시 이미지 또는 '사진 준비 중').
class _Gallery extends StatefulWidget {
  final Stay stay;
  const _Gallery({required this.stay});

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  final c = PageController();
  int i = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.s.loadPhotos(widget.stay);
    });
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final st = widget.stay;
    final urls = [
      ...st.assetPhotos,
      ...(st.photos ?? [?st.image]),
    ];
    final n = urls.isEmpty ? 1 : urls.length;
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: Stack(
        children: [
          PageView.builder(
            controller: c,
            itemCount: n,
            onPageChanged: (v) => setState(() => i = v),
            itemBuilder: (_, k) => urls.isEmpty
                ? StayPhoto(st, k: k)
                : StayPhoto(st, url: urls[k], k: k % 3),
          ),
          Positioned(
            left: 14,
            top: top + 12,
            child: RoundBtn(
              label: '뒤로',
              icon: Icons.chevron_left,
              onTap: () => goBack(context, 'results'),
            ),
          ),
          Positioned(
            right: 14,
            bottom: 32,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xAA111111),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${i + 1} / $n',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          if (urls.isNotEmpty && !urls[i].startsWith('assets/'))
            Positioned(
              left: 14,
              bottom: 32,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0x88111111),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  '사진 · 한국관광공사',
                  style: TextStyle(color: Colors.white, fontSize: 10),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
