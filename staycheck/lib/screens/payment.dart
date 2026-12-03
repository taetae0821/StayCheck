import 'package:flutter/material.dart';

import '../nav.dart';
import '../state.dart';
import '../widgets/ui.dart';

const payChecklist = [
  '필요 서류(동의서·신분증 사본)를 준비했어요',
  '환불 일정을 확인했어요',
  '숙소에 직접 확인했어요',
];

class PayCheckScreen extends StatelessWidget {
  const PayCheckScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    if (s.appr != 1) {
      return AppPage(
        top: const TopBar('결제 전 확인', back: 'detail'),
        children: [
          EmptyState(
            '아직 결제할 수 없어요',
            msg: '보호자 동의서를 운영자가 승인하면 결제할 수 있어요.',
            topPad: 50,
            action: Btn('내 요청 보기', onTap: () => go(context, 't-status')),
          ),
        ],
      );
    }
    return AppPage(
      band: const TestBand(),
      top: const TopBar('결제 전 확인', back: 't-status'),
      children: [
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      s.stay.n,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  VPill(s.stay.v),
                ],
              ),
              KVTable([
                ('이용일', s.dateText),
                ('인원', '${s.ppl}명 (객실 기준 요금)'),
                (
                  '숙박비',
                  Text(
                    '${s.price}원',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ]),
            ],
          ),
        ),
        const H2('환불 일정'),
        const KVTable([
          ('~11.14 취소', '100% 환불'),
          ('~11.18 취소', '50% 환불'),
          ('11.19~ 취소', '환불 없음'),
        ], keyWidth: 110),
        const SizedBox(height: 8),
        for (var i = 0; i < payChecklist.length; i++)
          CheckLine(
            payChecklist[i],
            value: s.payChecks[i],
            onChanged: (v) => s.update(() => s.payChecks[i] = v),
          ),
        Field(
          '결제 수단',
          ChoiceGroup(
            options: const ['카드', '간편결제', '계좌이체'],
            isOn: (v) => s.pay == v,
            onTap: (v) => s.update(() => s.pay = v),
          ),
        ),
        Btn(
          '${s.price}원 테스트 결제',
          onTap: s.payChecks.every((x) => x)
              ? () => go(context, 't-pin')
              : null,
        ),
        Text(
          '시연용 결제예요. 실제 결제 대행사와 연결되어 있지 않아요.',
          style: TextStyle(color: p.mu, fontSize: 12),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

/// 비밀번호 키 입력 (목업 key()). 결제가 끝나면 true.
bool pressPinKey(AppState s, String d) {
  var done = false;
  s.update(() {
    if (d == '←') {
      if (s.pin.isNotEmpty) s.pin = s.pin.substring(0, s.pin.length - 1);
    } else if (s.pin.length < 6) {
      s.pin += d;
    }
    if (s.pin.length == 6) {
      if (s.pin == '111111') {
        s.pinMsg = 'fail';
      } else {
        s.pinMsg = '';
        s.paid = true;
        s.book();
        done = true;
      }
      s.pin = '';
    }
  });
  return done;
}

class PinScreen extends StatelessWidget {
  const PinScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    void cancel() {
      s.update(() {
        s.pin = '';
        s.pinMsg = '';
      });
      goBack(context, 't-pay');
    }

    return Scaffold(
      backgroundColor: const Color(0x990A0C0B),
      body: Column(
        children: [
          const TestBand(),
          const Spacer(),
          Container(
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
            child: SafeArea(
              top: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${s.pay} 비밀번호',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Muted(
                    'StayCheck 테스트 · ${s.price}원 · 출금되지 않아요',
                    align: TextAlign.center,
                    size: 15,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < 6; i++)
                          Container(
                            width: 14,
                            height: 14,
                            margin: const EdgeInsets.symmetric(horizontal: 5),
                            decoration: BoxDecoration(
                              color: i < s.pin.length ? p.pr : p.bd,
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (s.pinMsg == 'fail')
                    InfoBox.text('승인에 실패했어요. 다시 입력해 주세요.', color: p.no)
                  else
                    const Muted(
                      '시연: 아무 6자리 (111111은 실패)',
                      align: TextAlign.center,
                      size: 15,
                    ),
                  const SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                    childAspectRatio: 2.4,
                    children: [
                      for (final d in const [
                        '1', '2', '3', '4', '5', '6', //
                        '7', '8', '9', '', '0', '←',
                      ])
                        if (d.isEmpty)
                          const SizedBox.shrink()
                        else
                          Material(
                            color: p.bg,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(color: p.bd),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () {
                                if (pressPinKey(s, d)) go(context, 't-done');
                              },
                              child: Center(
                                child: Text(
                                  d,
                                  semanticsLabel: d == '←' ? '지우기' : d,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                    ],
                  ),
                  Btn(
                    '취소',
                    secondary: true,
                    margin: const EdgeInsets.only(top: 12),
                    onTap: cancel,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PayDoneScreen extends StatelessWidget {
  const PayDoneScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return AppPage(
      top: const TopBar('결제 완료'),
      children: [
        const SizedBox(height: 24),
        const H1('테스트 결제 완료', align: TextAlign.center),
        Muted(
          '주문번호 TEST-20261118-001 · ${s.price}원',
          align: TextAlign.center,
          size: 15,
        ),
        if (s.myReservations.isNotEmpty) ...[
          const H2('예약 내용', margin: EdgeInsets.only(top: 28, bottom: 4)),
          CardBox(
            child: KVTable([
              ('숙소', '${s.stay.n} · ${s.room.n}'),
              ('일정', s.dateText),
              ('투숙객', '${s.guests.join(', ')} (${s.guests.length}명)'),
            ]),
          ),
        ],
        const H2('이제 할 일', margin: EdgeInsets.only(top: 28, bottom: 10)),
        const Text('· 필요 서류 준비 (보호자 동의서·신분증 사본)'),
        const SizedBox(height: 10),
        const Text('· 환불 마감 11.14 확인'),
        const SizedBox(height: 10),
        Btn('내 예약 보기', onTap: () => go(context, 'my-bookings')),
        Btn(
          '내 요청으로 돌아가기',
          secondary: true,
          onTap: () => go(context, 't-status'),
        ),
        Btn('홈으로', secondary: true, onTap: () => go(context, 'home')),
      ],
    );
  }
}
