import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data.dart';
import '../nav.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/ui.dart';

const consentLink = 'https://stay.check/consent/Xy7k2';

class ConsentRequestScreen extends StatefulWidget {
  const ConsentRequestScreen({super.key});

  @override
  State<ConsentRequestScreen> createState() => _ConsentRequestScreenState();
}

class _ConsentRequestScreenState extends State<ConsentRequestScreen> {
  bool copied = false;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return AppPage(
      top: const TopBar('보호자 동의서 작성', back: 'detail'),
      children: [
        CardBox(
          child: KVTable([
            ('숙소', '${s.stay.n} · ${s.room.n}'),
            ('일정', '11.21 ~ 11.22 (1박)'),
            ('인원', '${s.ppl}명'),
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
          Btn('진행 상태 보기', onTap: () => go(context, 't-status')),
          Btn(
            '(시연) 보호자 화면 열기',
            secondary: true,
            onTap: () => go(context, 'g1'),
          ),
        ] else
          Btn('동의서 링크 만들기', onTap: () => s.update(() => s.linkMade = true)),
      ],
    );
  }
}

class StatusScreen extends StatelessWidget {
  const StatusScreen({super.key});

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
      ('링크 보내기', done(s.linkMade)),
      ('보호자 본인확인', done(s.auth)),
      ('동의서 제출', done(s.submitted)),
      ('운영자 승인', (av, at)),
      ('숙박 결제', done(s.paid)),
    ];

    return AppPage(
      top: TopBar('내 요청 · ${s.stay.n}'),
      bottom: const RoleTabs('u', 't-status'),
      children: [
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
        else if (s.appr == 1)
          const DarkNote('운영자가 승인했어요', '이제 숙박 결제를 할 수 있어요.', big: true)
        else
          InfoBox.text('운영자가 승인하면 결제할 수 있어요.'),
        for (var i = 0; i < items.length; i++)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              border: i == items.length - 1
                  ? null
                  : Border(bottom: BorderSide(color: p.bd)),
            ),
            child: Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: p.ac,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(
                      color: ink,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(items[i].$1)),
                VPill(items[i].$2.$1, items[i].$2.$2),
              ],
            ),
          ),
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
        Btn('내 문의 보기', secondary: true, onTap: () => go(context, 't-inq')),
        Btn('새로고침', secondary: true, onTap: () => s.update()),
        Btn('(시연) 보호자 화면 열기', secondary: true, onTap: () => go(context, 'g1')),
      ],
    );
  }
}
