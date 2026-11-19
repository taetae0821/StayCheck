import 'package:flutter/material.dart';

import '../data.dart';
import '../nav.dart';
import '../state.dart';
import '../widgets/ui.dart';

/// 고른 질문으로 문의 글 초안을 만든다 (목업 mk()).
String draftInquiry(AppState s) {
  final picked = [
    for (var i = 0; i < inquiryQuestions.length; i++)
      if (s.qs[i]) inquiryQuestions[i],
  ];
  return '안녕하세요, ${s.stay.n} 담당자님. 11월 21일 ${s.lv} ${s.ppl}명이 보호자 없이 '
      '${s.room.n}에서 1박 숙박이 가능한지 문의드립니다. ${picked.join(', ')}도 알려 주세요.';
}

void sendInquiry(AppState s) {
  s.update(() {
    s.inquiries.insert(
      0,
      Inquiry(
        id: DateTime.now().millisecondsSinceEpoch,
        mine: true,
        stay: s.cur,
        n: s.stay.n,
        room: s.room.n,
        text: s.msg.trim(),
        ai: true,
        edited: s.edited,
        answered: false,
        reply: '',
        d: '11.19',
      ),
    );
    s.gen = false;
    s.msg = '';
    s.edited = false;
  });
}

class InquiryScreen extends StatelessWidget {
  const InquiryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    return AppPage(
      top: TopBar('${s.stay.n}에 문의하기', back: 'detail'),
      children: s.gen
          ? [
              Wrap(
                spacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Pill('AI 작성', p.pe),
                  Muted('${s.edited ? '직접 수정함 · ' : ''}수정할 수 있어요'),
                ],
              ),
              const SizedBox(height: 6),
              TextIn(
                value: s.msg,
                minLines: 7,
                semanticLabel: '메시지',
                onChanged: (v) => s.update(() {
                  s.msg = v;
                  s.edited = v != s.baseMsg;
                }),
              ),
              const InfoBox(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: '문의는 앱으로 숙소 운영자에게 전달돼요. 운영자에게는 '),
                      TextSpan(
                        text: 'AI 작성',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      TextSpan(text: ' 표시가 함께 보여요.'),
                    ],
                  ),
                ),
              ),
              Btn(
                '문의 보내기',
                onTap: s.msg.trim().length > 4
                    ? () {
                        sendInquiry(s);
                        go(context, 't-inq');
                      }
                    : null,
              ),
              const Muted('AI가 쓴 글이에요. 보내기 전에 꼭 확인하세요.'),
              Btn(
                '질문 다시 고르기',
                secondary: true,
                onTap: () => s.update(() => s.gen = false),
              ),
            ]
          : [
              const H1('무엇이 궁금하세요?'),
              const Muted('고른 질문으로 AI가 문의 글을 만들어 줘요.', size: 15),
              const SizedBox(height: 10),
              for (var i = 0; i < inquiryQuestions.length; i++)
                CheckLine(
                  inquiryQuestions[i],
                  boxed: true,
                  value: s.qs[i],
                  onChanged: (v) => s.update(() => s.qs[i] = v),
                ),
              Btn(
                '메시지 만들기',
                onTap: s.qs.any((x) => x)
                    ? () => s.update(() {
                        s.msg = s.baseMsg = draftInquiry(s);
                        s.edited = false;
                        s.gen = true;
                      })
                    : null,
              ),
            ],
    );
  }
}

/// 답변 상태 배지
Widget answerPill(Inquiry x) =>
    x.answered ? const VPill(V.ok, '답변 완료') : const VPill(V.co, '답변 대기');

/// AI 작성 표시
class AiMark extends StatelessWidget {
  final Inquiry x;
  const AiMark(this.x, {super.key});
  @override
  Widget build(BuildContext context) {
    if (!x.ai) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Pill('AI 작성', context.pal.pe),
        if (x.edited) ...[const SizedBox(width: 4), const Muted('수정함')],
      ],
    );
  }
}

class MyInquiriesScreen extends StatelessWidget {
  const MyInquiriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    final list = s.inquiries.where((x) => x.mine).toList();
    return AppPage(
      top: const TopBar('내 문의', back: 't-status'),
      bottom: const RoleTabs('u', 't-status'),
      children: [
        if (list.isEmpty)
          const EmptyState('보낸 문의가 없어요', msg: '숙소 상세에서 문의를 보낼 수 있어요.')
        else
          for (final x in list)
            CardBox(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${x.n} · ${x.room}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      answerPill(x),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(children: [Muted('${x.d} '), AiMark(x)]),
                  ),
                  Text(x.text),
                  if (x.answered)
                    InfoBox(
                      color: p.ok,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '운영자 답변',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(x.reply),
                        ],
                      ),
                    )
                  else
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Muted('운영자가 확인하면 여기에 답변이 보여요.'),
                    ),
                ],
              ),
            ),
      ],
    );
  }
}
