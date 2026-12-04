import 'package:flutter/material.dart';

import '../data.dart';
import '../nav.dart';
import '../state.dart';
import '../widgets/kit.dart';
import '../widgets/ui.dart';
import 'bookings.dart';
import 'guardian.dart';

const adminEmail = 'admin@stay.check';
const adminPw = 'admin';

/// 운영자/관리자 로그인. 성공하면 이동할 라우트, 실패하면 null.
String? staffLogin(AppState s, String email, String pw) {
  final e = email.trim();
  if (e == adminEmail && pw == adminPw) {
    s.update(() => s.staff = 'admin');
    return 'ad-home';
  }
  final a = s.accounts.where((a) => a.email == e).firstOrNull;
  if (a == null || a.pw != pw) return null;
  s.update(() => s.staff = a.email);
  return 'op-home';
}

extension OpX on AppState {
  OpAccount? get opAccount =>
      accounts.where((a) => a.email == staff).firstOrNull;

  /// 내 숙소: 관리자가 맡긴 숙소 + 내가 앱에서 등록한 숙소.
  List<Stay> get opStays {
    final assigned =
        opAccount?.stay ?? (staff == 'admin' ? null : featuredName);
    final me = meKey;
    return {
      if (assigned != null && assigned.isNotEmpty) ?stayByName(assigned),
      // 관리자가 승인한 내 등록 요청 (새 숙소 또는 공공데이터 숙소 연결)
      for (final r in stayRequests)
        if (r.approved && r.owner == me) ?stayByName(r.stayName),
    }.toList();
  }

  List<String> get opStayNames => [for (final s in opStays) s.n];

  /// 지금 보고 있는 숙소 이름 (고르지 않았으면 첫 숙소, 없으면 추천 숙소로 시연).
  String get opStay =>
      opCur ?? opStays.firstOrNull?.n ?? opAccount?.stay ?? featuredName;

  /// 내 숙소의 요청. 운영자가 없는 시연용 제휴 숙소의 요청은 어느 운영자든 처리한다.
  bool get hasRequestForOp =>
      submitted &&
      (opStayNames.contains(stay.n) ||
          (demoPartner(stay) && !operatedStays.contains(stay.n)));
  int get pendingRequests => hasRequestForOp && appr == 0 ? 1 : 0;

  /// 내 숙소 전체의 답변 대기 문의 (숙소 이름을 주면 그 숙소만)
  int pendingInquiriesFor([String? name]) => inquiries
      .where(
        (x) =>
            (name == null ? opStayNames.contains(x.n) : x.n == name) &&
            !x.answered,
      )
      .length;
  int get pendingInquiries => pendingInquiriesFor();
}

/// 운영자 정책 저장: 이 숙소의 입실 판정이 바뀐다. 실패하면 오류 문구.
String? savePolicy(AppState s) {
  final pol = s.policy;
  final b = int.tryParse(pol.base), m = int.tryParse(pol.max);
  if (b == null || m == null || b < 1 || b > m) {
    return '인원을 올바르게 입력해 주세요 (기준 ≤ 최대)';
  }
  final docs = pol.docs.join('·');
  final (V v, String reason) = switch (pol.esc) {
    '필수' => (V.no, '보호자 동행 필수'),
    '조건부' => (
      V.co,
      docs.isEmpty ? '보호자 전화 확인 시 입실 가능' : '$docs 제출 시 조건부 입실 가능',
    ),
    _ => (V.ok, docs.isEmpty ? '보호자 미동행 입실 가능' : '$docs 제출 시 입실 가능'),
  };
  s.update(() {
    policies[s.opStay] = StayPolicy(
      v: v,
      reason: reason,
      summary:
          '${pol.lvs.isEmpty ? '학생' : pol.lvs.join('·')}을 받아요. 기준 $b명 · 최대 $m명, '
          '${pol.pay}예요. 취소·환불 규정은 결제 전에 꼭 확인해 주세요.',
      fresh: 20,
      docs: pol.docs.isEmpty ? 10 : 20,
      cancel: pol.pay == '전액 선결제' ? 20 : 10,
      checked: '11.19',
      requiredDocs: pol.docs,
    );
    StayDb.sort();
    s.policySaved = '저장했어요 · 확인일 11.19 · 앱 표시: ${v.label}';
  });
  final saved = policies[s.opStay]!;
  s.bg((b) => b.savePolicy(s.opStay, saved.toJson()));
  return null;
}

class _Stat extends StatelessWidget {
  final String label, value;
  final VoidCallback? onTap;
  const _Stat(this.label, this.value, {this.onTap});

  @override
  Widget build(BuildContext context) => Expanded(
    child: CardBox(
      margin: const EdgeInsets.symmetric(vertical: 6),
      onTap: onTap,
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
}

class StatRow extends StatelessWidget {
  final List<Widget> stats;
  const StatRow(this.stats, {super.key});
  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var i = 0; i < stats.length; i++) ...[
        if (i > 0) const SizedBox(width: 8),
        stats[i],
      ],
    ],
  );
}

/// 운영자 홈: 숙소 정책 관리.
/// 운영자 홈: 내 숙소 목록. 숙소를 누르면 정책 수정 · 문의로 간다.
class OpHomeScreen extends StatelessWidget {
  const OpHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    final list = s.opStays;
    final names = s.opStayNames;
    final upcoming =
        s.reservations
            .where(
              (r) => names.contains(r.stayName) && !r.isPast(DateTime.now()),
            )
            .toList()
          ..sort((a, b) => a.checkIn.compareTo(b.checkIn));
    return AppPage(
      top: const TopBar('내 숙소'),
      bottom: const RoleTabs('o', 'op-home'),
      children: [
        StatRow([
          _Stat(
            '승인 대기',
            '${s.pendingRequests}건',
            onTap: () => go(context, 'op-req'),
          ),
          _Stat(
            '문의 대기',
            '${s.pendingInquiries}건',
            onTap: () => go(context, 'op-inq'),
          ),
        ]),
        if (upcoming.isNotEmpty) ...[
          const H2('다가오는 예약'),
          for (final r in upcoming.take(3))
            CardBox(
              margin: const EdgeInsets.symmetric(vertical: 4),
              onTap: () {
                s.update(() => s.opCur = r.stayName);
                go(context, 'op-stay');
              },
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${dayLabel(r.checkIn)} · ${r.nights}박',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Muted('${r.stayName} · ${r.room}'),
                        Muted('${r.guests.join(', ')} (${r.people}명)'),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
        ],
        H2('숙소 ${list.length}곳'),
        if (list.isEmpty)
          const EmptyState('아직 숙소가 없어요', msg: '숙소를 등록하면 관리자가 확인한 뒤 여기에 나와요.'),
        for (final st in list)
          CardBox(
            margin: const EdgeInsets.symmetric(vertical: 6),
            onTap: () {
              s.update(() {
                s.opCur = st.n;
                s.policySaved = '';
              });
              go(context, 'op-stay');
            },
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        st.n,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Muted('${st.type} · ${st.addr}'),
                      if (s.pendingInquiriesFor(st.n) > 0)
                        Muted('답변 대기 문의 ${s.pendingInquiriesFor(st.n)}건'),
                    ],
                  ),
                ),
                VPill(st.v),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        Btn(
          '숙소 등록',
          icon: Icons.add,
          secondary: true,
          onTap: () => go(context, 'op-add'),
        ),
        // 승인 대기 · 반려된 등록 요청
        if (s.myStayRequests.any((r) => !r.approved)) ...[
          const H2('등록 요청'),
          for (final r in s.myStayRequests.where((r) => !r.approved))
            CardBox(
              margin: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          r.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      VPill(r.pending ? V.pe : V.no, r.statusLabel),
                    ],
                  ),
                  Muted('${r.type} · ${r.address}'),
                  if (r.claim != null) Muted('공공데이터 숙소 「${r.claim}」에 연결 요청'),
                  if (r.pending)
                    const Muted('관리자가 확인하면 내 숙소에 나오고 예약을 받을 수 있어요.'),
                  if (!r.pending && r.reason.isNotEmpty)
                    InfoBox.text('반려 사유: ${r.reason}', color: p.no),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

/// 숙소 한 곳: 정책 수정 · 문의
class OpStayScreen extends StatefulWidget {
  const OpStayScreen({super.key});

  @override
  State<OpStayScreen> createState() => _OpStayScreenState();
}

class _OpStayScreenState extends State<OpStayScreen> {
  String tab = '정책 수정';

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final st = stayByName(s.opStay);
    final waiting = s.pendingInquiriesFor(s.opStay);
    final booked = s
        .reservationsFor(s.opStay)
        .where((r) => !r.isPast(DateTime.now()))
        .length;
    final inqLabel = waiting > 0 ? '문의 $waiting' : '문의';
    final bookLabel = booked > 0 ? '예약 $booked' : '예약';
    return AppPage(
      top: TopBar(s.opStay, back: 'op-home'),
      bottom: const RoleTabs('o', 'op-home'),
      children: [
        if (st != null)
          CardBox(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${st.type} · ${st.loc}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Muted(st.addr),
                    ],
                  ),
                ),
                VPill(st.v, '앱 표시: ${st.v.label}'),
              ],
            ),
          ),
        const SizedBox(height: 8),
        Segmented(
          options: ['정책 수정', inqLabel, bookLabel],
          value: switch (tab) {
            '문의' => inqLabel,
            '예약' => bookLabel,
            _ => '정책 수정',
          },
          onChanged: (v) => setState(
            () => tab = v.startsWith('문의')
                ? '문의'
                : v.startsWith('예약')
                ? '예약'
                : '정책 수정',
          ),
        ),
        const SizedBox(height: 8),
        switch (tab) {
          '문의' => StayInquiries(s.opStay),
          '예약' => StayBookings(s.opStay),
          _ => const PolicyForm(),
        },
      ],
    );
  }
}

/// 숙소 하나의 문의 목록 (누르면 문의 상세로)
class StayInquiries extends StatelessWidget {
  final String stayName;
  const StayInquiries(this.stayName, {super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final list = s.inquiries.where((x) => x.n == stayName).toList();
    if (list.isEmpty) return const EmptyState('받은 문의가 없어요');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final x in list)
          CardBox(
            margin: const EdgeInsets.symmetric(vertical: 6),
            onTap: () =>
                Navigator.of(context).pushNamed('op-inq-d', arguments: x.id),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${x.d} · ${x.room}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    x.answered
                        ? const VPill(V.ok, '답변 완료')
                        : const VPill(V.co, '답변 대기'),
                  ],
                ),
                const SizedBox(height: 4),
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

/// 청소년 숙박 정책 입력 (지금 보고 있는 숙소에 저장)
class PolicyForm extends StatelessWidget {
  const PolicyForm({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    final pol = s.policy;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Muted('입력한 정책으로 학생에게 입실 판정을 보여 줘요.'),
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Field(
                '보호자 동행',
                first: true,
                ChoiceGroup(
                  options: const ['필수', '조건부', '불필요'],
                  isOn: (v) => pol.esc == v,
                  onTap: (v) => s.update(() => pol.esc = v),
                ),
              ),
              Field(
                '받는 학교급',
                ChoiceGroup(
                  options: const ['중학생', '고등학생'],
                  isOn: pol.lvs.contains,
                  onTap: (v) => s.update(
                    () => pol.lvs.contains(v)
                        ? pol.lvs.remove(v)
                        : pol.lvs.add(v),
                  ),
                ),
              ),
              Field(
                '필요 서류',
                ChoiceGroup(
                  options: const ['동의서', '신분증 사본', '가족관계증명서'],
                  isOn: pol.docs.contains,
                  onTap: (v) => s.update(
                    () => pol.docs.contains(v)
                        ? pol.docs.remove(v)
                        : pol.docs.add(v),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Field(
                      '기준 인원',
                      TextIn(
                        value: pol.base,
                        keyboard: TextInputType.number,
                        onChanged: (v) => pol.base = v,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Field(
                      '최대 인원',
                      TextIn(
                        value: pol.max,
                        keyboard: TextInputType.number,
                        onChanged: (v) => pol.max = v,
                      ),
                    ),
                  ),
                ],
              ),
              Field(
                '결제 방식',
                ChoiceGroup(
                  options: const ['전액 선결제', '현장 결제'],
                  isOn: (v) => pol.pay == v,
                  onTap: (v) => s.update(() => pol.pay = v),
                ),
              ),
            ],
          ),
        ),
        if (s.policySaved.isNotEmpty) InfoBox.text(s.policySaved, color: p.ok),
        Btn(
          '정책 저장',
          onTap: () {
            final err = savePolicy(s);
            if (err != null) {
              s.update(() => s.policySaved = '');
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(err)));
            }
          },
        ),
      ],
    );
  }
}

/// 운영자 숙소 등록: 등록하면 학생 앱의 숙소 목록에도 나온다.
class OpAddStayScreen extends StatefulWidget {
  const OpAddStayScreen({super.key});

  @override
  State<OpAddStayScreen> createState() => _OpAddStayScreenState();
}

class _OpAddStayScreenState extends State<OpAddStayScreen> {
  String name = '', type = '펜션', address = '', tel = '', rooms = '';
  String err = '';
  bool busy = false;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    return AppPage(
      top: const TopBar('숙소 등록', back: 'op-home'),
      bottom: const RoleTabs('o', 'op-home'),
      children: [
        const Muted(
          '등록을 요청하면 관리자에게 알림이 가요. 관리자가 승인하면 학생 앱에 나오고 예약을 받을 수 있어요. '
          '공공데이터에 이미 있는 숙소면 그 숙소에 연결을 요청해요.',
        ),
        Field(
          '숙소 이름',
          first: true,
          TextIn(value: name, onChanged: (v) => setState(() => name = v)),
        ),
        Field(
          '유형',
          ChoiceGroup(
            options: registerTypes,
            isOn: (v) => type == v,
            onTap: (v) => setState(() => type = v),
          ),
        ),
        Field(
          '주소',
          TextIn(
            value: address,
            hint: '예: 강원특별자치도 강릉시 사천면 해안로 123',
            onChanged: (v) => setState(() => address = v),
          ),
        ),
        Field(
          '전화번호',
          TextIn(
            value: tel,
            keyboard: TextInputType.phone,
            onChanged: (v) => setState(() => tel = v),
          ),
        ),
        Field(
          '객실 수',
          TextIn(
            value: rooms,
            keyboard: TextInputType.number,
            onChanged: (v) => setState(() => rooms = v),
          ),
        ),
        if (err.isNotEmpty) InfoBox.text(err, color: p.no),
        Btn(
          busy ? '요청 중…' : '등록 요청하기',
          onTap: busy
              ? null
              : () async {
                  setState(() => busy = true);
                  final e = await s.registerStay(
                    name: name,
                    type: type,
                    address: address,
                    tel: tel,
                    rooms: int.tryParse(rooms.trim()) ?? 0,
                  );
                  if (!context.mounted) return;
                  setState(() {
                    busy = false;
                    err = e ?? '';
                  });
                  if (e == null) {
                    go(context, 'op-home');
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('등록 요청을 보냈어요. 관리자가 승인하면 내 숙소에 나와요.'),
                      ),
                    );
                  }
                },
        ),
      ],
    );
  }
}

class OpRequestsScreen extends StatelessWidget {
  const OpRequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final pendingTab = s.reqTab == '승인 대기';
    final show = s.hasRequestForOp && (pendingTab ? s.appr == 0 : s.appr != 0);
    return AppPage(
      top: TopBar('승인 요청 · 대기 ${s.pendingRequests}건'),
      bottom: const RoleTabs('o', 'op-req'),
      children: [
        ChoiceGroup(
          options: const ['승인 대기', '처리 완료'],
          isOn: (v) => s.reqTab == v,
          onTap: (v) => s.update(() => s.reqTab = v),
        ),
        if (!show)
          EmptyState(
            pendingTab ? '대기 중인 요청이 없어요' : '처리한 요청이 없어요',
            msg: '보호자가 동의서를 제출하면 여기에 보여요.',
          )
        else
          CardBox(
            onTap: () => go(context, 'op-req-d'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${s.stName.isEmpty ? '이○○' : s.stName} 님 · ${s.room.n}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    switch (s.appr) {
                      1 => const VPill(V.ok, '승인'),
                      2 => const VPill(V.no, '반려'),
                      _ => const VPill(V.co, '확인 필요'),
                    },
                  ],
                ),
                Muted('${s.dateText} · ${s.ppl}명 · ${s.stLevel}'),
                Muted(
                  '보호자 ${s.gName} (${s.gRel}) · 본인확인 ${s.auth ? '완료' : '미완료'}',
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// 승인 처리 (외부에서 테스트할 수 있게 분리)
void approveRequest(AppState s) => s.update(() {
  s.appr = 1;
  s.reqTab = '처리 완료';
});

void rejectRequest(AppState s, String reason) => s.update(() {
  s.appr = 2;
  s.rejectReason = reason.trim();
  s.reqTab = '처리 완료';
});

class OpRequestDetailScreen extends StatefulWidget {
  const OpRequestDetailScreen({super.key});

  @override
  State<OpRequestDetailScreen> createState() => _OpRequestDetailState();
}

class _OpRequestDetailState extends State<OpRequestDetailScreen> {
  String reason = '';

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    final age = ageOf(s.stBirth);
    return AppPage(
      top: const TopBar('요청 상세', back: 'op-req'),
      bottom: const RoleTabs('o', 'op-req'),
      children: [
        const H2('예약 요청', margin: EdgeInsets.only(bottom: 10)),
        KVTable([
          ('학생', '${s.stName} · 만 $age세 · ${s.stLevel}'),
          ('객실', '${s.stay.n} · ${s.room.n}'),
          ('일정', s.dateText),
          ('인원', '${s.ppl}명 · 보호자 미동행'),
        ]),
        const H2('보호자'),
        KVTable([
          ('이름', '${s.gName} (${s.gRel})'),
          ('연락처', s.gPhone),
          (
            '본인확인',
            Align(
              alignment: Alignment.centerLeft,
              child: s.auth
                  ? VPill(V.ok, '${s.tel} 휴대폰 인증 완료')
                  : const VPill(V.no, '미완료'),
            ),
          ),
          ('동의 항목', '필수 3개 동의${s.agree[3] ? ' · 알림 수신' : ''}'),
        ]),
        const H2('제출 서류'),
        CardBox(
          margin: EdgeInsets.zero,
          child: Row(
            children: [
              Icon(Icons.description_outlined, color: p.pr),
              const SizedBox(width: 10),
              Expanded(child: Text(s.file.isEmpty ? '없음' : s.file)),
            ],
          ),
        ),
        if (s.fileChecked)
          InfoBox.text('AI 확인: 서류의 보호자 이름·관계가 입력 정보와 일치해요.', color: p.ok),
        const H2('서명'),
        const SignaturePad(readOnly: true, height: 120),
        if (s.appr == 0) ...[
          const H2('확인 체크'),
          CheckLine(
            '가족관계증명서의 보호자 이름과 관계를 확인했어요',
            value: s.opChecks[0],
            onChanged: (v) => s.update(() => s.opChecks[0] = v),
          ),
          CheckLine(
            '학생 나이·학교급이 숙소 정책(${s.policy.lvs.join('·')})에 맞아요',
            value: s.opChecks[1],
            onChanged: (v) => s.update(() => s.opChecks[1] = v),
          ),
          Btn(
            '승인하기',
            onTap: s.opChecks.every((x) => x)
                ? () {
                    approveRequest(s);
                    goBack(context, 'op-req');
                  }
                : null,
          ),
          const H2('반려'),
          TextIn(
            value: reason,
            minLines: 3,
            hint: '반려 사유 (학생에게 그대로 보여요)',
            onChanged: (v) => setState(() => reason = v),
          ),
          Btn(
            '반려하기',
            secondary: true,
            onTap: reason.trim().length > 1
                ? () {
                    rejectRequest(s, reason);
                    goBack(context, 'op-req');
                  }
                : null,
          ),
        ] else
          InfoBox(
            color: s.appr == 1 ? p.ok : p.no,
            child: Text(
              s.appr == 1
                  ? '승인했어요. 학생이 결제할 수 있어요.'
                  : '반려했어요 · ${s.rejectReason}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        const SizedBox(height: 4),
        Text(
          '서류는 처리 후 30일 뒤 자동으로 삭제돼요.',
          style: TextStyle(color: p.mu, fontSize: 12),
        ),
      ],
    );
  }
}
