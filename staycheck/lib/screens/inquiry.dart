import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data.dart';
import '../nav.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/kit.dart';
import '../widgets/ui.dart';

/// 고른 질문으로 문의 글 기본 문구를 만든다 (AI를 쓸 수 없을 때).
String draftInquiry(AppState s) {
  final picked = [
    for (var i = 0; i < inquiryQuestions.length; i++)
      if (s.qs[i]) inquiryQuestions[i],
  ];
  final ask = picked.isEmpty ? '' : ' ${picked.join(', ')}도 알려 주세요.';
  final note = s.qOther.trim();
  return '안녕하세요, ${s.stay.n} 담당자님. ${s.checkIn.month}월 ${s.checkIn.day}일 ${s.lv} ${s.ppl}명이 보호자 없이 '
      '1박 숙박이 가능한지 문의드립니다.$ask${note.isEmpty ? '' : ' 그리고 $note'}';
}

/// AI 글이 있으면 AI 글, 없으면 기본 문구
String _base(AppState s) => s.aiDraft ?? draftInquiry(s);

/// 지금 보이는 문의 글 (직접 고치지 않았으면 AI 글 또는 최신 기본 문구).
String inquiryText(AppState s) => s.edited ? s.msg : _base(s);

void sendInquiry(AppState s) {
  final text = inquiryText(s).trim();
  final edited = s.edited;
  late final Inquiry q;
  s.update(() {
    s.inquiries.insert(
      0,
      q = Inquiry(
        id: DateTime.now().millisecondsSinceEpoch,
        mine: true,
        stay: s.cur,
        n: s.stay.n,
        room: s.room.n,
        text: text,
        ai: true,
        edited: s.edited,
        answered: false,
        reply: '',
        d: '11.19',
      ),
    );
    s.msg = '';
    s.edited = false;
  });
  // DB에 저장하고, DB가 붙인 번호로 바꾼다 (운영자 답변이 이 번호로 간다).
  s.bg((b) async {
    q.id = await b.addInquiry(
      stayId: q.stay,
      stayName: q.n,
      room: q.room,
      body: text,
      ai: true,
      edited: edited,
    );
  });
}

class InquiryScreen extends StatelessWidget {
  const InquiryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    final text = inquiryText(s);
    final tel = s.stay.tel;
    final canUse =
        (s.qs.any((x) => x) || s.qOther.trim().isNotEmpty) &&
        text.trim().length > 4;

    void copy(String t, String done) {
      Clipboard.setData(ClipboardData(text: t));
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(done)));
    }

    return AppPage(
      top: TopBar('${s.stay.n}에 문의하기', back: 'detail'),
      bottom: Container(
        decoration: BoxDecoration(
          color: p.card,
          border: Border(top: BorderSide(color: p.bd)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Btn(
                '문의 글 복사하기',
                icon: Icons.copy_rounded,
                margin: EdgeInsets.zero,
                onTap: canUse ? () => copy(text, '문의 글을 복사했어요') : null,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  LinkBtn(
                    '질문 다시 고르기',
                    icon: Icons.refresh,
                    onTap: () => s.update(() {
                      s.qs = [false, false, false, false];
                      s.qOther = '';
                      s.msg = '';
                      s.edited = false;
                      s.aiDraft = null;
                      s.aiMsg = '';
                    }),
                  ),
                  Text('·', style: TextStyle(color: p.mu)),
                  LinkBtn(
                    '앱으로 보내기',
                    icon: Icons.send_outlined,
                    onTap: canUse
                        ? () {
                            sendInquiry(s);
                            go(context, 't-inq');
                          }
                        : null,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      children: [
        const Text(
          '무엇이 궁금하세요?',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            letterSpacing: -.6,
          ),
        ),
        const SizedBox(height: 2),
        const Muted('고르고 적으면 AI가 숙소에 보낼 문의 글로 정리해 줘요.', size: 13),
        const SizedBox(height: 6),
        GroupCard(
          children: [
            for (var i = 0; i < inquiryQuestions.length; i++)
              _Q(
                inquiryQuestions[i],
                value: s.qs[i],
                onChanged: (v) => s.update(() {
                  s.qs[i] = v;
                  s.aiDraft = null;
                }),
              ),
          ],
        ),
        const Label('더 궁금한 점'),
        TextIn(
          value: s.qOther,
          minLines: 3,
          hint: '예: 저녁에 바비큐 그릴을 쓸 수 있나요? 체크인을 조금 늦게 해도 될까요?',
          semanticLabel: '더 궁금한 점',
          onChanged: (v) => s.update(() {
            s.qOther = v;
            s.qs[3] = v.trim().isNotEmpty;
            s.aiDraft = null;
          }),
        ),
        const SizedBox(height: 10),
        Btn(
          s.aiBusy
              ? 'AI가 정리하는 중…'
              : s.aiDraft == null
              ? 'AI로 문의 글 정리하기'
              : 'AI로 다시 정리하기',
          icon: Icons.auto_awesome,
          secondary: s.aiDraft != null,
          margin: EdgeInsets.zero,
          onTap: s.aiBusy || !(s.qs.any((x) => x) || s.qOther.trim().isNotEmpty)
              ? null
              : s.makeAiDraft,
        ),
        if (s.aiMsg.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Muted(s.aiMsg, size: 12),
          ),
        const Label('AI가 만든 문의 글'),
        CardBox(
          margin: EdgeInsets.zero,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: deep,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.auto_awesome, size: 12, color: p.ac),
                        const SizedBox(width: 3),
                        Text(
                          s.aiDraft == null ? '기본 문구' : 'AI 작성',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Muted(s.edited ? '직접 수정함' : '직접 수정할 수 있어요', size: 11),
                ],
              ),
              Theme(
                data: Theme.of(context).copyWith(
                  inputDecorationTheme: const InputDecorationTheme(
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 8),
                    isDense: true,
                  ),
                ),
                child: TextIn(
                  value: text,
                  minLines: 4,
                  semanticLabel: '문의 글',
                  onChanged: (v) => s.update(() {
                    s.msg = v;
                    s.edited = v != _base(s);
                  }),
                ),
              ),
            ],
          ),
        ),
        CardBox(
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: p.ac.withValues(alpha: .45),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.call_outlined, size: 18, color: deep),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '숙소 연락처',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    Muted(tel.isEmpty ? '등록된 번호가 없어요' : tel, size: 12),
                  ],
                ),
              ),
              OutlinedButton(
                onPressed: tel.isEmpty
                    ? null
                    : () => copy(tel, '전화번호 $tel 을 복사했어요'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: p.tx,
                  side: BorderSide(color: p.tx),
                  minimumSize: const Size(52, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  '전화',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(top: 10),
          child: Muted(
            'AI가 쓴 글이에요. 보내기 전에 꼭 확인하세요. 앱으로 보내면 운영자에게 AI 작성 표시가 함께 보여요.',
            size: 11.5,
          ),
        ),
      ],
    );
  }
}

/// 체크 목록 한 줄 (카드 안)
class _Q extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _Q(this.label, {required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => onChanged(!value),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 22,
            child: Checkbox(
              value: value,
              onChanged: (v) => onChanged(v ?? false),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 13.5))),
        ],
      ),
    ),
  );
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
      top: const TopBar('내 문의', back: 'login'),
      bottom: const RoleTabs('u', 'login'),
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
