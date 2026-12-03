import 'package:flutter/material.dart';

import '../nav.dart';
import '../state.dart';
import '../widgets/ui.dart';
import 'inquiry.dart';
import 'operator.dart';

String _who(Inquiry x) => x.mine ? '이○○' : '박○○';

/// 운영자 답변 (목업 ans()).
void answerInquiry(AppState s, int id, String reply) {
  s.update(() {
    final x = s.inquiries.firstWhere((y) => y.id == id);
    x.answered = true;
    x.reply = reply.trim();
  });
  s.bg((b) => b.answerInquiry(id, reply.trim()));
}

class OpInboxScreen extends StatelessWidget {
  const OpInboxScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final names = s.opStayNames;
    final list = s.inquiries.where((x) => names.contains(x.n)).toList();
    return AppPage(
      top: TopBar('문의함 · 대기 ${s.pendingInquiries}건'),
      bottom: const RoleTabs('o', 'op-inq'),
      children: [
        if (list.isEmpty) const EmptyState('받은 문의가 없어요'),
        for (final x in list)
          CardBox(
            onTap: () =>
                Navigator.of(context).pushNamed('op-inq-d', arguments: x.id),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        names.length > 1
                            ? '${x.n} · ${_who(x)} 님'
                            : '${_who(x)} 님 · ${x.room}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    answerPill(x),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 2, bottom: 6),
                  child: Row(children: [Muted('${x.d} '), AiMark(x)]),
                ),
                Muted(
                  x.text.length > 56 ? '${x.text.substring(0, 56)}…' : x.text,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class OpInquiryDetailScreen extends StatefulWidget {
  const OpInquiryDetailScreen({super.key});

  @override
  State<OpInquiryDetailScreen> createState() => _OpInquiryDetailState();
}

class _OpInquiryDetailState extends State<OpInquiryDetailScreen> {
  String reply = '';

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    final id = ModalRoute.of(context)?.settings.arguments as int?;
    final x =
        s.inquiries.where((y) => y.id == id).firstOrNull ?? s.inquiries.first;
    return AppPage(
      top: const TopBar('문의 상세', back: 'op-inq'),
      bottom: const RoleTabs('o', 'op-inq'),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${_who(x)} 님',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            answerPill(x),
          ],
        ),
        Muted('${x.d} · ${x.n} · ${x.room}'),
        if (x.ai)
          InfoBox(
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              children: [
                Pill('AI 작성', p.pe),
                Text(
                  'StayCheck AI가 작성을 도운 문의예요. '
                  '${x.edited ? '보낸 사람이 내용을 수정했어요.' : '보낸 사람이 내용을 확인하고 보냈어요.'}',
                ),
              ],
            ),
          ),
        const H2('문의 내용'),
        CardBox(margin: EdgeInsets.zero, child: Text(x.text)),
        const H2('답변'),
        if (x.answered)
          InfoBox.text(x.reply, color: p.ok)
        else ...[
          TextIn(
            value: reply,
            minLines: 4,
            semanticLabel: '답변',
            onChanged: (v) => setState(() => reply = v),
          ),
          Btn(
            '답변 보내기',
            onTap: reply.trim().length > 1
                ? () {
                    answerInquiry(s, x.id, reply);
                    goBack(context, 'op-inq');
                  }
                : null,
          ),
        ],
      ],
    );
  }
}
