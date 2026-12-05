import 'package:flutter/material.dart';

import '../nav.dart';
import '../state.dart';
import '../widgets/ui.dart';
import 'request.dart' show consentLink;

/// 학생 ↔ 보호자 채팅: 학생이 동의서 링크를 보내고, 보호자가 눌러 동의서를 연다.
/// 시연 영상용으로 위쪽 버튼을 누르면 보호자 쪽 화면으로 바꿔 볼 수 있다.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final c = TextEditingController();

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  void _send(AppState s) {
    final t = c.text.trim();
    if (t.isEmpty) return;
    s.sendChat(t);
    c.clear();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    final guard = s.chatAsGuardian;
    // 상대 이름: 학생 쪽에서는 보호자, 보호자 쪽에서는 자녀
    final other = guard
        ? (s.stName.isEmpty ? '우리 아이' : s.stName)
        : (s.gName.isEmpty ? '보호자' : s.gName);
    final msgs = s.chat.reversed.toList();

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: Column(
          children: [
            TopBar(
              other,
              back: 't-status',
              trailing: TextButton(
                onPressed: () =>
                    s.update(() => s.chatAsGuardian = !s.chatAsGuardian),
                child: Text(
                  guard ? '(시연) 학생으로 보기' : '(시연) 보호자로 보기',
                  style: TextStyle(
                    color: p.mu,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            Expanded(
              // 최신 메시지가 아래에 오도록 거꾸로 쌓는다
              child: ListView.builder(
                reverse: true,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                itemCount: msgs.length,
                itemBuilder: (_, i) {
                  final m = msgs[i];
                  final mine = m.fromStudent != guard;
                  return _Bubble(m, mine: mine, guard: guard);
                },
              ),
            ),
            _InputBar(
              controller: c,
              // 학생만, 동의서 링크를 만든 뒤에 링크를 붙여 보낼 수 있다
              onLink: !guard && s.linkMade
                  ? () => s.sendChat(consentLink, link: true)
                  : null,
              onSend: () => _send(s),
            ),
          ],
        ),
      ),
    );
  }
}

String _hm(DateTime d) {
  final h = d.hour, m = d.minute.toString().padLeft(2, '0');
  return '${h < 12 ? '오전' : '오후'} ${h % 12 == 0 ? 12 : h % 12}:$m';
}

/// 말풍선: 내 메시지는 오른쪽 진한 색, 상대 메시지는 왼쪽 흰색.
class _Bubble extends StatelessWidget {
  final ChatMsg m;
  final bool mine, guard;
  const _Bubble(this.m, {required this.mine, required this.guard});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final time = Text(_hm(m.at), style: TextStyle(fontSize: 11, color: p.mu));
    final body = m.link
        ? _LinkCard(guard: guard)
        : Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * .68,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: mine ? p.pr : p.card,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(18),
                topRight: const Radius.circular(18),
                bottomLeft: Radius.circular(mine ? 18 : 4),
                bottomRight: Radius.circular(mine ? 4 : 18),
              ),
            ),
            child: Text(
              m.text,
              style: TextStyle(
                fontSize: 15,
                height: 1.45,
                color: mine ? p.onpr : p.tx,
              ),
            ),
          );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: mine
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (mine) ...[time, const SizedBox(width: 6)],
          Flexible(child: body),
          if (!mine) ...[const SizedBox(width: 6), time],
        ],
      ),
    );
  }
}

/// 동의서 링크 카드: 숙소·일정을 보여 주고, 누르면 보호자 동의서가 열린다.
class _LinkCard extends StatelessWidget {
  final bool guard;
  const _LinkCard({required this.guard});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    return Container(
      width: MediaQuery.sizeOf(context).width * .68,
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: p.ac.withValues(alpha: .35),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: const Row(
              children: [
                Icon(Icons.verified_user_outlined, size: 20),
                SizedBox(width: 8),
                Text(
                  '보호자 동의서',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.stay.n,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Muted('${s.dateText} · ${s.ppl}명', size: 12.5),
                const SizedBox(height: 6),
                Text(
                  consentLink,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: p.mu),
                ),
                const Muted('72시간 동안 유효해요', size: 11.5),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
            child: Btn(
              guard ? '동의서 작성하기' : '동의서 열기',
              margin: EdgeInsets.zero,
              onTap: () => go(context, 'g1'),
            ),
          ),
        ],
      ),
    );
  }
}

/// 아래 입력창: (학생) 링크 붙이기 · 글 입력 · 보내기
class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback? onLink;
  final VoidCallback onSend;
  const _InputBar({
    required this.controller,
    required this.onLink,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      color: p.card,
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      child: Row(
        children: [
          if (onLink != null)
            IconButton(
              tooltip: '동의서 링크 보내기',
              onPressed: onLink,
              icon: Icon(Icons.link, color: p.tx),
            ),
          Expanded(
            child: TextField(
              controller: controller,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              style: TextStyle(color: p.tx, fontSize: 15),
              decoration: InputDecoration(
                hintText: '메시지 입력',
                fillColor: p.mu.withValues(alpha: .08),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 11,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Material(
            color: p.pr,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onSend,
              child: SizedBox.square(
                dimension: 42,
                child: Icon(Icons.arrow_upward, color: p.onpr, size: 22),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
