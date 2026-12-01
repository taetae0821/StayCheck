import 'package:flutter/material.dart';

import '../data.dart';
import '../nav.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/kit.dart';
import '../widgets/ui.dart';

/// 보호자 동의서 작성 흐름 (g1 ~ g6).
/// 목업 원본의 이 부분은 전달받지 못해, 목업 상태값(mn, mb, gn, tel, tm, tries, file, sg …)을
/// 근거로 화면을 구성했다.
const guardSteps = ['요청 확인', '학생·보호자 정보', '동의 항목', '본인확인과 서류', '서명'];

/// 시연용 인증번호
const demoCode = '123456';

const agreeItems = [
  '(필수) 자녀의 보호자 미동행 숙박에 동의해요',
  '(필수) 개인정보 수집·이용에 동의해요',
  '(필수) 숙소 이용 규칙(음주·흡연 금지, 22시 이후 소음 금지)을 자녀에게 안내했어요',
  '(선택) 입·퇴실 알림을 받을게요',
];

class _GuardPage extends StatelessWidget {
  final int step;
  final String back;
  final List<Widget> children;
  final Widget? bottom;
  const _GuardPage({
    required this.step,
    required this.back,
    required this.children,
    this.bottom,
  });

  @override
  Widget build(BuildContext context) => AppPage(
    top: TopBar(
      '보호자 동의서',
      back: back,
      trailing: Muted('$step / ${guardSteps.length}', size: 13),
    ),
    header: StepBar(step, guardSteps),
    bottom: bottom,
    children: children,
  );
}

Widget _next(BuildContext context, String label, VoidCallback? onTap) => FixBar(
  children: [
    Expanded(
      child: Btn(label, margin: EdgeInsets.zero, onTap: onTap),
    ),
  ],
);

// ── g1 요청 확인 ──
class GuardIntroScreen extends StatelessWidget {
  const GuardIntroScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    return _GuardPage(
      step: 1,
      back: 't-status',
      bottom: _next(context, '동의서 작성 시작', () => go(context, 'g2')),
      children: [
        const H1('자녀가 숙박 동의를\n요청했어요'),
        const Muted('내용을 확인하고 동의서를 작성해 주세요. 5분 정도 걸려요.', size: 15),
        CardBox(
          child: KVTable([
            ('요청자', '이○○ (학생)'),
            ('숙소', '${s.stay.n} · ${s.room.n}'),
            ('주소', s.stay.addr),
            ('일정', '11.21 ~ 11.22 (1박)'),
            ('인원', '${s.ppl}명 · 보호자 미동행'),
          ]),
        ),
        const H2('동의서 내용'),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: p.mu.withValues(alpha: .08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Text(
            '1. 보호자는 자녀가 위 일정에 보호자 없이 숙박하는 것에 동의합니다.\n'
            '2. 보호자는 숙소의 이용 규칙을 자녀에게 안내합니다.\n'
            '3. 비상시 숙소가 보호자에게 연락하는 것에 동의합니다.\n'
            '4. 제출한 서류는 확인 후 30일 뒤 자동으로 삭제됩니다.',
            style: TextStyle(fontSize: 13, height: 1.6),
          ),
        ),
        InfoBox.text('휴대폰 본인확인과 가족관계증명서로 보호자임을 확인해요.', color: p.co),
      ],
    );
  }
}

// ── g2 학생·보호자 정보 ──
class GuardInfoScreen extends StatelessWidget {
  const GuardInfoScreen({super.key});

  static String? studentError(AppState s) {
    if (s.stBirth.isEmpty) return null;
    final a = ageOf(s.stBirth);
    if (a < 0) return '생년월일 8자리를 입력해 주세요 (예: 20090315)';
    if (a >= 19) return '만 19세 이상은 보호자 동의서가 필요 없어요';
    if (a < 13) return '만 13세 미만은 보호자 동행이 필요해요';
    return null;
  }

  static bool valid(AppState s) =>
      s.stName.trim().isNotEmpty &&
      s.stBirth.isNotEmpty &&
      studentError(s) == null &&
      s.gName.trim().isNotEmpty &&
      RegExp(r'^01\d{8,9}$').hasMatch(s.gPhone);

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    final err = studentError(s);
    return _GuardPage(
      step: 2,
      back: 'g1',
      bottom: _next(context, '다음', valid(s) ? () => go(context, 'g3') : null),
      children: [
        const H2('학생 정보', margin: EdgeInsets.only(bottom: 4)),
        Field(
          '이름',
          TextIn(
            value: s.stName,
            onChanged: (v) => s.update(() => s.stName = v),
          ),
        ),
        Field(
          '생년월일 (8자리)',
          TextIn(
            value: s.stBirth,
            keyboard: TextInputType.number,
            maxLength: 8,
            hint: '20090315',
            onChanged: (v) => s.update(() => s.stBirth = v),
          ),
        ),
        if (err != null) InfoBox.text(err, color: p.no),
        Field(
          '학교급',
          ChoiceGroup(
            options: const ['중학생', '고등학생'],
            isOn: (v) => s.stLevel == v,
            onTap: (v) => s.update(() => s.stLevel = v),
          ),
        ),
        const H2('보호자 정보'),
        Field(
          '보호자 이름',
          TextIn(value: s.gName, onChanged: (v) => s.update(() => s.gName = v)),
        ),
        Field(
          '학생과의 관계',
          ChoiceGroup(
            options: const ['모', '부', '법정대리인'],
            isOn: (v) => s.gRel == v,
            onTap: (v) => s.update(() => s.gRel = v),
          ),
        ),
        Field(
          '비상 연락처',
          TextIn(
            value: s.gPhone,
            keyboard: TextInputType.phone,
            hint: '01012345678',
            maxLength: 11,
            onChanged: (v) => s.update(() => s.gPhone = v),
          ),
        ),
      ],
    );
  }
}

// ── g3 동의 항목 ──
class GuardAgreeScreen extends StatelessWidget {
  const GuardAgreeScreen({super.key});

  static bool valid(AppState s) => s.agree.take(3).every((x) => x);

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final all = s.agree.every((x) => x);
    return _GuardPage(
      step: 3,
      back: 'g2',
      bottom: _next(context, '다음', valid(s) ? () => go(context, 'g4') : null),
      children: [
        const H1('동의 항목을\n확인해 주세요'),
        CheckLine(
          '전체 동의',
          boxed: true,
          value: all,
          onChanged: (v) =>
              s.update(() => s.agree = List.filled(agreeItems.length, v)),
        ),
        for (var i = 0; i < agreeItems.length; i++)
          CheckLine(
            agreeItems[i],
            value: s.agree[i],
            onChanged: (v) => s.update(() => s.agree[i] = v),
          ),
      ],
    );
  }
}

// ── g4 본인확인과 서류 ──
class GuardAuthScreen extends StatelessWidget {
  const GuardAuthScreen({super.key});

  static String? birthError(AppState s) {
    if (s.guardBirth.isEmpty) return null;
    final a = ageOf6(s.guardBirth);
    if (a < 0) return '생년월일 앞 6자리를 입력해 주세요 (예: 900101)';
    if (a < 19) return '만 19세 미만은 보호자로 본인확인을 할 수 없어요';
    return null;
  }

  static bool canSend(AppState s) =>
      s.guardBirth.isNotEmpty &&
      birthError(s) == null &&
      RegExp(r'^01\d{8,9}$').hasMatch(s.guardHp);

  static bool valid(AppState s) => s.auth && s.file.isNotEmpty;

  static void send(AppState s) => s.update(() {
    s.authPhase = 1;
    s.tries = 3;
    s.code = '';
    s.authMsg = '';
    s.startAuthTimer();
  });

  static void verify(AppState s) => s.update(() {
    if (s.timeLeft <= 0 || s.tries <= 0) return;
    if (s.code == demoCode) {
      s.auth = true;
      s.authPhase = 2;
      s.authMsg = '';
      s.stopAuthTimer();
    } else {
      s.tries--;
      s.code = '';
      s.authMsg = s.tries > 0 ? '인증번호가 맞지 않아요 (남은 횟수 ${s.tries}회)' : 'lock';
      if (s.tries <= 0) s.stopAuthTimer();
    }
  });

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    final bErr = birthError(s);
    final expired = s.authPhase == 1 && s.timeLeft <= 0;
    final locked = s.authMsg == 'lock';

    return _GuardPage(
      step: 4,
      back: 'g3',
      bottom: _next(context, '다음', valid(s) ? () => go(context, 'g5') : null),
      children: [
        const _Title('본인확인과 서류', '보호자 본인이 맞는지 확인해요.'),
        const Label('통신사'),
        Segmented(
          options: const ['SKT', 'KT', 'LGU+', '알뜰폰'],
          value: s.tel,
          onChanged: s.auth ? (_) {} : (v) => s.update(() => s.tel = v),
        ),
        GroupCard(
          margin: const EdgeInsets.only(top: 12),
          children: [
            _KvInput(
              '생년월일 앞 6자리',
              value: s.guardBirth,
              hint: '900101',
              max: 6,
              enabled: !s.auth,
              keyboard: TextInputType.number,
              onChanged: (v) => s.update(() => s.guardBirth = v),
            ),
            _KvInput(
              '휴대폰 번호',
              value: s.guardHp,
              hint: '01012345678',
              max: 11,
              enabled: !s.auth,
              keyboard: TextInputType.phone,
              onChanged: (v) => s.update(() => s.guardHp = v),
            ),
          ],
        ),
        if (bErr != null) InfoBox.text(bErr, color: p.no),
        if (s.auth)
          _OkBox('휴대폰 본인확인이 완료됐어요')
        else ...[
          Btn(
            s.authPhase == 0 ? '인증번호 받기' : '인증번호 다시 받기',
            secondary: s.authPhase == 1,
            onTap: canSend(s) ? () => send(s) : null,
          ),
          if (s.authPhase == 1) ...[
            GroupCard(
              margin: EdgeInsets.zero,
              children: [
                _KvInput(
                  '인증번호 6자리',
                  value: s.code,
                  max: 6,
                  keyboard: TextInputType.number,
                  onChanged: (v) => s.update(() => s.code = v),
                  trailing: Text(
                    fmtTime(s.timeLeft.clamp(0, 999)),
                    key: const Key('timer'),
                    style: TextStyle(
                      color: p.no,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
            if (expired)
              InfoBox.text('입력 시간이 지났어요. 인증번호를 다시 받아 주세요.', color: p.no)
            else if (locked)
              InfoBox.text('입력 횟수를 넘었어요. 인증번호를 다시 받아 주세요.', color: p.no)
            else if (s.authMsg.isNotEmpty)
              InfoBox.text(s.authMsg, color: p.no)
            else
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Muted('시연: 인증번호는 $demoCode 이에요', size: 12),
              ),
            Btn(
              '확인',
              onTap: s.code.length == 6 && !expired && !locked
                  ? () => verify(s)
                  : null,
            ),
          ],
        ],
        const Label('가족관계증명서'),
        if (s.file.isEmpty)
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => s.update(() {
              s.file = '가족관계증명서.pdf';
              s.fileChecked = true;
            }),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.bd, width: 1.5),
              ),
              child: Column(
                children: [
                  Icon(Icons.upload_file, color: p.mu),
                  const SizedBox(height: 4),
                  const Muted('눌러서 파일 올리기 (PDF·JPG)'),
                  const Muted('시연: 예시 파일이 첨부돼요', size: 11),
                ],
              ),
            ),
          )
        else
          CardBox(
            margin: EdgeInsets.zero,
            padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: p.ac.withValues(alpha: .45),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.description_outlined,
                    size: 18,
                    color: deep,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.file,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      const Muted('최근 3개월 이내 발급분', size: 11),
                    ],
                  ),
                ),
                Text(
                  '업로드 완료',
                  style: TextStyle(
                    color: p.ok,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
                IconButton(
                  tooltip: '파일 삭제',
                  onPressed: () => s.update(() {
                    s.file = '';
                    s.fileChecked = false;
                  }),
                  icon: Icon(Icons.close, size: 18, color: p.mu),
                ),
              ],
            ),
          ),
        if (s.fileChecked)
          InfoBox.text(
            'AI 서류 확인: 보호자 이름(${s.gName.isEmpty ? '보호자' : s.gName})과 관계(${s.gRel})가 서류와 일치해요. 운영자가 한 번 더 확인해요.',
            color: p.ok,
          ),
        const Padding(
          padding: EdgeInsets.only(top: 10),
          child: Muted('만 19세 미만은 보호자로 본인확인을 할 수 없어요.', size: 12),
        ),
      ],
    );
  }
}

class _Title extends StatelessWidget {
  final String title, sub;
  const _Title(this.title, this.sub);
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w900,
          letterSpacing: -.6,
        ),
      ),
      const SizedBox(height: 2),
      Muted(sub, size: 13),
    ],
  );
}

class _OkBox extends StatelessWidget {
  final String text;
  const _OkBox(this.text);
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: p.ok.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.verified_user_outlined, size: 18, color: p.ok),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: p.ok,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 왼쪽 라벨 · 오른쪽 굵은 입력 한 줄
class _KvInput extends StatefulWidget {
  final String label, value;
  final String? hint;
  final int max;
  final bool enabled;
  final TextInputType? keyboard;
  final ValueChanged<String> onChanged;
  final Widget? trailing;
  const _KvInput(
    this.label, {
    required this.value,
    required this.onChanged,
    required this.max,
    this.hint,
    this.enabled = true,
    this.keyboard,
    this.trailing,
  });

  @override
  State<_KvInput> createState() => _KvInputState();
}

class _KvInputState extends State<_KvInput> {
  late final c = TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(_KvInput old) {
    super.didUpdateWidget(old);
    if (widget.value != c.text) c.text = widget.value;
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Row(
        children: [
          Text(widget.label, style: TextStyle(color: p.mu, fontSize: 13)),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: c,
              enabled: widget.enabled,
              onChanged: widget.onChanged,
              keyboardType: widget.keyboard,
              maxLength: widget.max,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: p.tx,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
              decoration: InputDecoration(
                hintText: widget.hint,
                counterText: '',
                semanticCounterText: widget.label,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          if (widget.trailing != null) ...[
            const SizedBox(width: 10),
            widget.trailing!,
          ],
        ],
      ),
    );
  }
}

// ── g5 서명 ──
class GuardDocsScreen extends StatelessWidget {
  const GuardDocsScreen({super.key});

  static bool valid(AppState s) =>
      s.file.isNotEmpty && s.sign.any((stroke) => stroke.length > 1);

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return _GuardPage(
      step: 5,
      back: 'g4',
      bottom: _next(
        context,
        '동의서 제출',
        valid(s)
            ? () {
                s.update(() {
                  s.submitted = true;
                  s.appr = 0;
                });
                go(context, 'g6');
              }
            : null,
      ),
      children: [
        const _Title('서명', '아래 칸에 보호자 서명을 해 주세요.'),
        const SizedBox(height: 12),
        CardBox(
          margin: EdgeInsets.zero,
          child: KVTable([
            ('숙소', '${s.stay.n} · ${s.room.n}'),
            ('학생', s.stName.isEmpty ? '이○○' : s.stName),
            ('보호자', '${s.gName.isEmpty ? '보호자' : s.gName} (${s.gRel})'),
            ('본인확인', s.auth ? '${s.tel} 휴대폰 인증 완료' : '미완료'),
            ('서류', s.file.isEmpty ? '없음' : s.file),
          ]),
        ),
        Row(
          children: [
            const Expanded(child: Label('서명')),
            TextButton(
              onPressed: () => s.update(() => s.sign = []),
              child: const Text('지우기'),
            ),
          ],
        ),
        const SignaturePad(),
      ],
    );
  }
}

class SignaturePad extends StatelessWidget {
  final bool readOnly;
  final double height;
  const SignaturePad({super.key, this.readOnly = false, this.height = 160});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    final pad = Container(
      height: height,
      decoration: BoxDecoration(
        color: p.card,
        border: Border.all(color: p.bd),
        borderRadius: BorderRadius.circular(14),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: CustomPaint(
          painter: _SignPainter(s.sign, p.tx),
          size: Size.infinite,
        ),
      ),
    );
    if (readOnly) return pad;
    return Semantics(
      label: '서명 입력 칸',
      child: GestureDetector(
        onPanStart: (d) => s.update(() => s.sign.add([d.localPosition])),
        onPanUpdate: (d) => s.update(() => s.sign.last.add(d.localPosition)),
        child: pad,
      ),
    );
  }
}

class _SignPainter extends CustomPainter {
  final List<List<Offset?>> strokes;
  final Color color;
  _SignPainter(this.strokes, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final st in strokes) {
      final pts = st.whereType<Offset>().toList();
      if (pts.length < 2) continue;
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (final o in pts.skip(1)) {
        path.lineTo(o.dx, o.dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ── g6 제출 완료 ──
class GuardDoneScreen extends StatelessWidget {
  const GuardDoneScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      top: const TopBar('제출 완료'),
      children: [
        EmptyState(
          '동의서를 제출했어요',
          msg: '숙소 운영자가 서류를 확인하면 자녀에게 알림이 가요. 결과는 문자로도 알려 드려요.',
          action: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Btn('(시연) 운영자 화면으로', onTap: () => go(context, 'staff-login')),
              Btn(
                '(시연) 학생 화면으로',
                secondary: true,
                onTap: () => go(context, 't-status'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
