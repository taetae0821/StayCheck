import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data.dart';
import '../nav.dart';
import '../state.dart';
import '../widgets/kit.dart';
import '../widgets/ui.dart';

const consentLink = 'https://stay.check/consent/Xy7k2';

class ConsentRequestScreen extends StatefulWidget {
  const ConsentRequestScreen({super.key});

  @override
  State<ConsentRequestScreen> createState() => _ConsentRequestScreenState();
}

class _ConsentRequestScreenState extends State<ConsentRequestScreen> {
  bool copied = false;

  Future<void> _pickDate(AppState s) async {
    final today = dateOnly(DateTime.now());
    final d = await showDatePicker(
      context: context,
      initialDate: s.checkIn.isBefore(today) ? today : s.checkIn,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
      helpText: '체크인 날짜',
    );
    if (d != null) s.update(() => s.checkIn = dateOnly(d));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    // 인원 수만큼 이름 칸을 맞춘다 (알림 없이 고치기만 해서 그리는 중에 해도 된다).
    if (s.guests.length != s.ppl) s.fitGuests();
    // 링크를 만든 뒤에는 일정·투숙객을 바꾸지 않는다.
    final editable = !s.linkMade;
    final namesOk =
        s.guests.length == s.ppl && s.guests.every((g) => g.trim().isNotEmpty);
    final fits = s.room.roomsFor(s.ppl, s.stay.policy) != null;
    Widget stepper(String label, int v, void Function(int) set, int min) => Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        SquareBtn(
          label: '$label 줄이기',
          size: 36,
          onTap: () {
            if (v > min) s.update(() => set(v - 1));
          },
          child: const Text('−', style: TextStyle(fontSize: 18)),
        ),
        SizedBox(
          width: 52,
          child: Text(
            label == '박 수' ? '$v박' : '$v명',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        SquareBtn(
          label: '$label 늘리기',
          size: 36,
          onTap: () => s.update(() => set(v + 1)),
          child: const Text('+', style: TextStyle(fontSize: 18)),
        ),
      ],
    );
    return AppPage(
      top: const TopBar('보호자 동의서 작성', back: 'detail'),
      children: [
        if (editable) ...[
          const H2('예약 정보'),
          CardBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        '체크인',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _pickDate(s),
                      icon: const Icon(Icons.calendar_today, size: 16),
                      label: Text(dayLabel(s.checkIn)),
                    ),
                  ],
                ),
                stepper('박 수', s.nights, (v) => s.nights = v, 1),
                const SizedBox(height: 8),
                stepper('인원', s.ppl, (v) {
                  s.ppl = v;
                  s.pplSet = true;
                  s.fitGuests();
                }, 1),
              ],
            ),
          ),
          const H2('투숙객 이름'),
          const Muted('함께 묵는 사람 모두의 이름을 적어 주세요. 숙소 운영자에게 전달돼요.'),
          for (var i = 0; i < s.guests.length; i++)
            Field(
              i == 0 ? '투숙객 1 (예약자)' : '투숙객 ${i + 1}',
              TextIn(
                value: s.guests[i],
                onChanged: (v) => s.update(() => s.guests[i] = v),
              ),
            ),
          if (!fits)
            InfoBox.text(
              '이 객실은 최대 ${s.room.m}명이라 ${s.ppl}명은 묵을 수 없어요. 인원을 줄여 주세요.',
              color: p.no,
            ),
        ],
        CardBox(
          child: KVTable([
            ('숙소', '${s.stay.n} · ${s.room.n}'),
            ('일정', s.dateText),
            ('인원', '${s.ppl}명'),
            if (!editable) ('투숙객', s.guests.join(', ')),
          ]),
        ),
        InfoBox.text('보호자가 휴대폰 본인확인을 하고 가족관계증명서를 올려요. 운영자가 확인하면 결제할 수 있어요.'),
        if (s.linkMade) ...[
          CardBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  '동의서 링크',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const Muted('$consentLink…', size: 15),
                const Muted('72시간 동안 유효해요'),
                Btn(
                  copied ? '복사했어요' : '링크 복사',
                  secondary: true,
                  onTap: () async {
                    await Clipboard.setData(
                      const ClipboardData(text: consentLink),
                    );
                    setState(() => copied = true);
                  },
                ),
              ],
            ),
          ),
          Btn(
            s.linkSent ? '보호자 채팅 보기' : '채팅으로 보호자에게 보내기',
            icon: Icons.chat_bubble_outline,
            onTap: () {
              if (!s.linkSent) {
                s.chatAsGuardian = false;
                s.sendChat(consentLink, link: true);
              }
              go(context, 'chat');
            },
          ),
          Btn(
            '진행 상태 보기',
            secondary: true,
            onTap: () => go(context, 't-status'),
          ),
          Btn(
            '(시연) 보호자 화면 열기',
            secondary: true,
            onTap: () => go(context, 'g1'),
          ),
        ] else
          Btn(
            '동의서 링크 만들기',
            onTap: namesOk && fits
                ? () => s.update(() => s.linkMade = true)
                : null,
          ),
      ],
    );
  }
}

class StatusScreen extends StatefulWidget {
  const StatusScreen({super.key});

  @override
  State<StatusScreen> createState() => _StatusScreenState();
}

class _StatusScreenState extends State<StatusScreen> {
  bool copied = false;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;

    final (V av, String at) = switch (s.appr) {
      1 => (V.ok, '승인'),
      2 => (V.no, '반려'),
      _ => s.submitted ? (V.co, '확인 중') : (V.pe, '대기'),
    };

    (V, String) done(bool b) => b ? (V.ok, '완료') : (V.pe, '대기');

    final items = [
      ('링크 보내기', done(s.linkMade), s.linkMade),
      ('보호자 본인확인', done(s.auth), s.auth),
      ('동의서 제출', done(s.submitted), s.submitted),
      ('운영자 승인', (av, at), s.appr == 1),
      ('숙박 결제', done(s.paid), s.paid),
    ];

    final cur = items.indexWhere((x) => !x.$3);

    // 지금 진행 중인 요청이 있는지 (링크를 만들었거나 그 뒤 단계)
    final active = s.linkMade || s.submitted || s.paid;
    // 지난 요청: 결제까지 끝난 예약. 지금 카드에 보이는 건은 빼고 최근 순.
    final past = s.myReservations
        .where(
          (r) => !(s.paid && r.stayName == s.stay.n && r.checkIn == s.checkIn),
        )
        .toList()
        .reversed
        .toList();

    return AppPage(
      top: const TopBar('내 요청', back: 'login'),
      bottom: const RoleTabs('u', 'login'),
      children: [
        if (!active)
          EmptyState(
            '진행 중인 요청이 없어요',
            msg: '숙소를 고르고 보호자 동의서 링크를 만들면\n여기서 진행 상황을 볼 수 있어요.',
            topPad: 24,
            action: Btn('숙소 둘러보기', onTap: () => go(context, 'home')),
          )
        else ...[
          const _Label('현재 요청'),
          // 현재 요청: 이 화면에서 유일한 카드. 요약과 진행 단계를 한 곳에 모은다.
          CardBox(
            margin: const EdgeInsets.only(bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        s.stay.n,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.4,
                          height: 1.3,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    VPill(av, at),
                  ],
                ),
                const SizedBox(height: 12),
                KVTable([
                  ('객실', s.room.n),
                  ('일정', s.dateText),
                  ('인원', '${s.ppl}명'),
                ]),
                const SizedBox(height: 20),
                Text(
                  '진행 단계',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: p.mu,
                  ),
                ),
                const SizedBox(height: 4),
                for (var i = 0; i < items.length; i++)
                  _Step(
                    label: items[i].$1,
                    pill: items[i].$2,
                    state: items[i].$3 ? 2 : (i == cur ? 1 : 0),
                    first: i == 0,
                    last: i == items.length - 1,
                  ),
              ],
            ),
          ),

          // 현재 상태 안내
          if (s.appr == 2)
            InfoBox(
              color: p.no,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '반려됐어요',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(s.rejectReason),
                ],
              ),
            )
          else if (s.paid)
            const DarkBanner('결제까지 모두 끝났어요', '입실 당일 필요 서류를 챙겨 주세요.')
          else if (s.appr == 1)
            const DarkBanner('운영자가 승인했어요', '이제 숙박 결제를 할 수 있어요.')
          else if (s.submitted)
            const DarkBanner(
              '운영자가 확인하고 있어요',
              '승인되면 결제할 수 있어요.',
              icon: Icons.hourglass_top,
            )
          else
            InfoBox.text('보호자가 동의서를 내고 운영자가 승인하면 결제할 수 있어요.'),

          // 동의서 링크: 카드 없이 한 줄
          if (s.linkMade)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Icon(Icons.link, color: p.mu, size: 20),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '보호자 동의서 링크',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        Muted('보낸 날부터 72시간 유효해요', size: 12),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      await Clipboard.setData(
                        const ClipboardData(text: consentLink),
                      );
                      if (mounted) setState(() => copied = true);
                    },
                    child: Text(
                      copied ? '복사됨' : '링크 복사',
                      style: TextStyle(
                        color: p.tx,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 4),

          // 결제 버튼
          if (s.appr == 2)
            Btn(
              '동의서 다시 작성',
              onTap: () {
                s.update(() {
                  s.submitted = false;
                  s.appr = 0;
                  s.auth = false;
                  s.authPhase = 0;
                  s.file = '';
                  s.fileChecked = false;
                  s.sign = [];
                  s.opChecks = [false, false];
                });
                go(context, 'g1');
              },
            )
          else
            Btn(
              s.paid ? '결제 완료' : '숙박 결제하기',
              onTap: s.appr == 1 && !s.paid ? () => go(context, 't-pay') : null,
            ),

          Center(
            child: LinkBtn(
              '진행 상태 새로고침',
              icon: Icons.refresh,
              onTap: () => s.update(),
            ),
          ),

          Wrap(
            alignment: WrapAlignment.center,
            children: [
              LinkBtn(
                '보호자 채팅',
                icon: Icons.forum_outlined,
                onTap: () => go(context, 'chat'),
              ),
              LinkBtn(
                '내 문의 보기',
                icon: Icons.chat_bubble_outline,
                onTap: () => go(context, 't-inq'),
              ),
              LinkBtn(
                '(시연) 보호자 화면',
                icon: Icons.open_in_new,
                onTap: () => go(context, 'g1'),
              ),
            ],
          ),
        ],

        // 지난 요청: 카드 없이 여백으로만 나눈 단순 목록
        if (past.isNotEmpty) ...[
          const SizedBox(height: 16),
          const _Label('지난 요청'),
          for (final r in past) _PastRow(r),
        ],
      ],
    );
  }
}

/// 섹션 이름 (현재 요청 / 지난 요청)
class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 8),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w800,
        letterSpacing: -.3,
      ),
    ),
  );
}

/// 지난 요청 한 줄: 숙소 · 일정/객실/인원 · 상태
class _PastRow extends StatelessWidget {
  final Reservation r;
  const _PastRow(this.r);

  @override
  Widget build(BuildContext context) {
    final over = r.isPast(DateTime.now());
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r.stayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -.2,
                  ),
                ),
                const SizedBox(height: 2),
                Muted('${r.dates} · ${r.room} · ${r.people}명', size: 12.5),
              ],
            ),
          ),
          const SizedBox(width: 12),
          VPill(over ? V.pe : V.ok, over ? '이용 완료' : '예약 확정'),
        ],
      ),
    );
  }
}

/// 진행 단계 한 줄: 동그라미(완료·현재·대기) + 세로선 + 이름 + 배지

class _Step extends StatelessWidget {
  final String label;
  final (V, String) pill;
  final int state;
  final bool first, last;

  const _Step({
    required this.label,
    required this.pill,
    required this.state,
    required this.first,
    required this.last,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final line = p.mu.withValues(alpha: .3);

    return SizedBox(
      height: 48,
      child: Row(
        children: [
          SizedBox(
            width: 24,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (!first)
                  Positioned(
                    top: 0,
                    bottom: 24,
                    child: Container(width: 2, color: line),
                  ),
                if (!last)
                  Positioned(
                    top: 24,
                    bottom: 0,
                    child: Container(width: 2, color: line),
                  ),
                Container(
                  width: 19,
                  height: 19,
                  decoration: BoxDecoration(
                    color: state == 2 ? p.pr : p.card,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: state == 0 ? line : p.pr,
                      width: 2,
                    ),
                  ),
                  child: state == 2
                      ? Icon(Icons.check, size: 12, color: p.onpr)
                      : state == 1
                      ? Center(
                          child: Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: p.pr,
                              shape: BoxShape.circle,
                            ),
                          ),
                        )
                      : null,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: state == 1 || state == 2
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: state == 0 ? p.mu : p.tx,
              ),
            ),
          ),
          VPill(pill.$1, pill.$2),
        ],
      ),
    );
  }
}
