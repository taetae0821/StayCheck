import 'dart:math';

import 'package:flutter/material.dart';

import '../data.dart';
import '../nav.dart';
import '../state.dart';
import '../widgets/ui.dart';
import '../services/backend.dart';
import 'account.dart';

/// 임시 비밀번호 (영문 소문자+숫자 8자)
String tempPassword([Random? r]) {
  const cs = 'abcdefghjkmnpqrstuvwxyz23456789';
  final rnd = r ?? Random.secure();
  return List.generate(8, (_) => cs[rnd.nextInt(cs.length)]).join();
}

/// 운영자 계정 추가. 실패하면 오류 문구, 성공하면 null.
String? addOperator(
  AppState s,
  String name,
  String email,
  String stay,
  String pw,
) {
  if (name.trim().isEmpty) return '이름을 입력해 주세요';
  if (!emailRe.hasMatch(email.trim())) return '이메일 형식이 맞지 않아요';
  if (s.accounts.any((a) => a.email == email.trim())) return '이미 있는 이메일이에요';
  if (pw.length < 4) return '비밀번호는 4자 이상이어야 해요 (임시 비밀번호를 만들어 보세요)';
  s.update(
    () => s.accounts.add(OpAccount(name.trim(), email.trim(), stay, pw)),
  );
  return null;
}

/// 운영자 계정 추가 (DB 모드면 Supabase 계정을 만든다).
Future<String?> createOperator(
  AppState s,
  String name,
  String email,
  String stay,
  String pw,
) async {
  if (!s.online) return addOperator(s, name, email, stay, pw);
  if (name.trim().isEmpty) return '이름을 입력해 주세요';
  if (!emailRe.hasMatch(email.trim())) return '이메일 형식이 맞지 않아요';
  if (pw.length < 6) return '비밀번호는 6자 이상이어야 해요 (임시 비밀번호를 만들어 보세요)';
  try {
    await s.backend!.createOperator(name, email, stay, pw);
    await s.loadOperators();
    return null;
  } catch (e) {
    return backendError(e);
  }
}

/// 운영자 계정 삭제 (DB 모드면 일반 회원으로 바꾼다).
Future<void> deleteOperator(AppState s, OpAccount a) async {
  s.update(() => s.accounts.remove(a));
  if (a.id != null) await s.bg((b) => b.removeOperator(a.id!));
}

class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    final counts = {
      for (final v in V.values) v: stays.where((x) => x.v == v).length,
    };
    final waiting = s.inquiries.where((x) => !x.answered).length;
    // 운영자가 연결된 숙소: 관리자가 맡긴 숙소 + 운영자가 직접 등록한 숙소
    final linked = {
      for (final a in s.accounts)
        if (a.stay.isNotEmpty) a.stay,
      for (final x in stays)
        if (x.source == 'operator') x.n,
    }.where((n) => stayByName(n) != null).length;
    final surveyed = stays
        .where(
          (x) => surveyPolicies.containsKey(x.n) && !policies.containsKey(x.n),
        )
        .length;
    final opPolicy = stays.where((x) => policies.containsKey(x.n)).length;
    final unchecked = stays.where((x) => x.policy == null).length;
    final registered = stays.where((x) => x.source == 'operator').length;
    Widget stat(String label, String value) => Expanded(
      child: CardBox(
        margin: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Muted(label),
            Text(
              value,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
    return AppPage(
      top: const TopBar('관리자 대시보드'),
      bottom: const RoleTabs('a', 'ad-home'),
      children: [
        if (s.pendingStayRequests > 0)
          CardBox(
            margin: const EdgeInsets.only(bottom: 8),
            borderColor: p.co,
            onTap: () => go(context, 'ad-req'),
            child: Row(
              children: [
                Icon(Icons.notifications_active, color: p.co),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '새 숙소 등록 요청 ${s.pendingStayRequests}건 · 확인이 필요해요',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        Row(
          children: [
            stat('영업 중 숙소', '${stays.length}곳'),
            const SizedBox(width: 8),
            stat('운영자 계정', '${s.accounts.length}명'),
          ],
        ),
        // 숙소 수와 운영자 수가 다른 이유: 숙소는 공공데이터 전체, 운영자는 앱에 가입한 곳만
        const H2('운영자 연결 현황'),
        CardBox(
          margin: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '운영자가 연결된 숙소 $linked곳 / ${stays.length}곳',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    '${(linked * 100 / stays.length).toStringAsFixed(1)}%',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: linked / stays.length,
                  minHeight: 8,
                  color: p.ok,
                  backgroundColor: p.bd,
                ),
              ),
              const SizedBox(height: 10),
              Muted(
                '숙소 목록은 강릉시 공공데이터(인허가) 전체라서, 앱에 가입한 운영자보다 훨씬 많아요. '
                '운영자가 없는 숙소는 숙소 문의 조사나 공공데이터로만 판정해요.',
                size: 12,
              ),
            ],
          ),
        ),
        const H2('정책은 어디서 왔나'),
        KVTable([
          ('운영자 저장', '$opPolicy곳'),
          ('숙소 문의 조사', '$surveyed곳'),
          ('정책 없음', '$unchecked곳 (추가 확인 필요)'),
          ('앱에서 등록', '$registered곳'),
          ('폐업 (목록 제외)', '${StayDb.closedCount}곳'),
        ], keyWidth: 110),
        const SizedBox(height: 8),
        Row(
          children: [
            stat('승인 대기', '${s.submitted && s.appr == 0 ? 1 : 0}건'),
            const SizedBox(width: 8),
            stat('답변 대기 문의', '$waiting건'),
          ],
        ),
        const H2('숙소 판정 현황'),
        CardBox(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              for (final v in V.values)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 92,
                        child: Text(
                          v.label,
                          style: TextStyle(fontSize: 12, color: p.mu),
                        ),
                      ),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: counts[v]! / stays.length,
                            minHeight: 8,
                            color: v.color(p),
                            backgroundColor: p.bd,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${counts[v]}곳',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const H2('숙소 목록 (상위 20곳)'),
        KVTable([
          for (final x in stays.take(20))
            (
              x.n,
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '점수 ${x.s} · ${x.loc}',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  VPill(x.v),
                ],
              ),
            ),
        ], keyWidth: 80),
      ],
    );
  }
}

/// 관리자: 운영자 계정 목록. 위쪽 + 를 누르면 새 계정을 만든다.
class AdminAccountsScreen extends StatelessWidget {
  const AdminAccountsScreen({super.key});

  Future<void> _add(BuildContext context) async {
    // 라우트가 Route<void> 라서 타입 없이 열고 결과만 확인한다.
    final email = await Navigator.of(context).pushNamed('ad-acc-new');
    if (email is! String || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$email 계정을 만들었어요. 임시 비밀번호를 운영자에게 따로 전달해 주세요.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    return AppPage(
      top: TopBar(
        '운영자 계정 ${s.accounts.length}명',
        trailing: RoundBtn(
          label: '새 운영자 계정',
          icon: Icons.add,
          border: true,
          onTap: () => _add(context),
        ),
      ),
      bottom: const RoleTabs('a', 'ad-acc'),
      children: [
        if (s.accounts.isEmpty)
          const EmptyState('운영자 계정이 없어요', msg: '오른쪽 위 + 를 눌러 만들어 주세요.'),
        for (final a in s.accounts)
          CardBox(
            margin: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        a.stay.isEmpty && s.stayNamesOf(a).isEmpty
                            ? '${a.name} · 숙소 없음'
                            : '${a.name} · ${s.stayNamesOf(a).join(', ')}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Muted(a.email),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    final yes = await showDialog<bool>(
                      context: context,
                      builder: (c) => AlertDialog(
                        title: const Text('계정을 삭제할까요?'),
                        content: Text(
                          s.online
                              ? '${a.name} (${a.email}) 계정의 운영자 권한을 없애요. 계정은 일반 회원으로 남아요.'
                              : '${a.name} (${a.email}) 운영자는 더 이상 로그인할 수 없어요.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(c, false),
                            child: const Text('취소'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(c, true),
                            child: const Text('삭제'),
                          ),
                        ],
                      ),
                    );
                    if (yes == true) await deleteOperator(s, a);
                  },
                  child: Text('삭제', style: TextStyle(color: p.no)),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// 관리자: 새 운영자 계정 만들기 (운영자 계정 화면의 + 에서 연다)
class AdminNewOperatorScreen extends StatefulWidget {
  const AdminNewOperatorScreen({super.key});

  @override
  State<AdminNewOperatorScreen> createState() => _AdminNewOperatorState();
}

class _AdminNewOperatorState extends State<AdminNewOperatorScreen> {
  String name = '', email = '', pw = '', err = '';
  bool busy = false;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    return AppPage(
      top: const TopBar('새 운영자 계정', back: 'ad-acc'),
      bottom: const RoleTabs('a', 'ad-acc'),
      children: [
        const Muted('계정만 만들어요. 숙소는 운영자가 로그인해서 직접 등록하고, 관리자가 승인하면 연결돼요.'),
        const SizedBox(height: 8),
        CardBox(
          margin: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Field(
                '이름',
                first: true,
                TextIn(value: name, onChanged: (v) => setState(() => name = v)),
              ),
              Field(
                '이메일',
                TextIn(
                  value: email,
                  keyboard: TextInputType.emailAddress,
                  onChanged: (v) => setState(() => email = v),
                ),
              ),
              Field(
                '임시 비밀번호',
                Row(
                  children: [
                    Expanded(
                      child: TextIn(
                        value: pw,
                        onChanged: (v) => setState(() => pw = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () => setState(() => pw = tempPassword()),
                      child: const Text('만들기'),
                    ),
                  ],
                ),
              ),
              if (err.isNotEmpty) InfoBox.text(err, color: p.no),
              Btn(
                busy ? '만드는 중…' : '계정 만들기',
                onTap: busy
                    ? null
                    : () async {
                        setState(() => busy = true);
                        // 숙소 없이 계정만 만든다
                        final e = await createOperator(s, name, email, '', pw);
                        if (!context.mounted) return;
                        if (e == null) {
                          Navigator.of(context).pop(email.trim());
                        } else {
                          setState(() {
                            busy = false;
                            err = e;
                          });
                        }
                      },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 관리자: 운영자 숙소 등록 요청 (승인하면 학생 앱에 공개되고 예약을 받는다)
class AdminStayRequestsScreen extends StatelessWidget {
  const AdminStayRequestsScreen({super.key});

  Future<void> _review(
    BuildContext context,
    StayRequest r, {
    required bool approve,
  }) async {
    final s = context.s;
    var reason = '';
    if (!approve) {
      final c = TextEditingController();
      final ok = await showDialog<bool>(
        context: context,
        builder: (d) => AlertDialog(
          title: const Text('반려 사유'),
          content: TextField(
            controller: c,
            autofocus: true,
            decoration: const InputDecoration(hintText: '예: 사업자 정보 확인 불가'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(d, false),
              child: const Text('취소'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(d, true),
              child: const Text('반려'),
            ),
          ],
        ),
      );
      reason = c.text;
      c.dispose();
      if (ok != true) return;
    }
    final e = await s.reviewStayRequest(r, approve: approve, reason: reason);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          e ??
              (approve
                  ? '${r.stayName}을(를) 승인했어요. 학생 앱에 공개됐어요.'
                  : '${r.name} 등록 요청을 반려했어요.'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final pending = s.stayRequests.where((r) => r.pending).toList()
      ..sort((a, b) => a.created.compareTo(b.created));
    final done = s.stayRequests.where((r) => !r.pending).toList()
      ..sort((a, b) => b.created.compareTo(a.created));
    Widget card(StayRequest r) => CardBox(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  r.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              VPill(
                r.pending ? V.pe : (r.approved ? V.ok : V.no),
                r.statusLabel,
              ),
            ],
          ),
          const SizedBox(height: 6),
          KVTable([
            ('요청자', s.requesterOf(r)),
            ('유형', r.type),
            ('주소', r.address),
            if (r.tel.isNotEmpty) ('전화', r.tel),
            ('객실', '${r.rooms}실'),
            if (r.claim != null) ('연결', '공공데이터 숙소 「${r.claim}」'),
            if (r.reason.isNotEmpty) ('반려 사유', r.reason),
          ], keyWidth: 64),
          if (r.pending)
            Row(
              children: [
                Expanded(
                  child: Btn(
                    '반려',
                    secondary: true,
                    onTap: () => _review(context, r, approve: false),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: Btn(
                    '승인',
                    onTap: () => _review(context, r, approve: true),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
    return AppPage(
      top: TopBar('숙소 등록 요청 · 대기 ${pending.length}건'),
      bottom: const RoleTabs('a', 'ad-req'),
      children: [
        if (pending.isEmpty)
          const EmptyState('승인을 기다리는 요청이 없어요')
        else ...[
          Muted(
            '운영자가 등록한 숙소예요. 사업자 정보를 확인하고 승인하면 학생 앱에 나오고 예약을 받을 수 있어요.',
            size: 12,
          ),
          for (final r in pending) card(r),
        ],
        if (done.isNotEmpty) ...[
          const H2('처리한 요청'),
          for (final r in done) card(r),
        ],
      ],
    );
  }
}
