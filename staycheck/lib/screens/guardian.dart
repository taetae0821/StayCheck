import 'package:flutter/material.dart';

import '../data.dart';
import '../nav.dart';
import '../state.dart';
import '../widgets/ui.dart';

/// 보호자 동의서 작성 흐름 (g1 ~ g6).
/// 목업 원본의 이 부분은 전달받지 못해, 목업 상태값(mn, mb, gn, tel, tm, tries, file, sg …)을
/// 근거로 화면을 구성했다.
const guardSteps = ['요청 확인', '학생·보호자 정보', '동의 항목', '휴대폰 본인확인', '서류·서명'];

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
    top: TopBar('보호자 동의서', back: back),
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
            ('주소', loc[s.cur]!),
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

// ── g4 휴대폰 본인확인 ──
class GuardAuthScreen extends StatelessWidget {
  const GuardAuthScreen({super.key});

  static String? birthError(AppState s) {
    if (s.guardBirth.isEmpty) return null;
    final a = ageOf(s.guardBirth);
    if (a < 0) return '생년월일 8자리를 입력해 주세요';
    if (a < 19) return '보호자는 만 19세 이상이어야 해요';
    return null;
  }

  static bool canSend(AppState s) =>
      s.guardBirth.isNotEmpty &&
      birthError(s) == null &&
      RegExp(r'^01\d{8,9}$').hasMatch(s.guardHp);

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
      bottom: _next(context, '다음', s.auth ? () => go(context, 'g5') : null),
      children: [
        const H1('휴대폰으로\n본인확인 해 주세요'),
        Muted(
          '${s.gName.isEmpty ? '보호자' : s.gName} 님 명의의 휴대폰이어야 해요.',
          size: 15,
        ),
        if (s.auth)
          InfoBox(
            color: p.ok,
            child: const Text(
              '본인확인을 마쳤어요',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          )
        else ...[
          Field(
            '통신사',
            ChoiceGroup(
              options: const ['SKT', 'KT', 'LG U+', '알뜰폰'],
              isOn: (v) => s.tel == v,
              onTap: (v) => s.update(() => s.tel = v),
            ),
          ),
          Field(
            '생년월일 (8자리)',
            TextIn(
              value: s.guardBirth,
              keyboard: TextInputType.number,
              maxLength: 8,
              hint: '19800101',
              onChanged: (v) => s.update(() => s.guardBirth = v),
            ),
          ),
          if (bErr != null) InfoBox.text(bErr, color: p.no),
          Field(
            '휴대폰 번호',
            TextIn(
              value: s.guardHp,
              keyboard: TextInputType.phone,
              maxLength: 11,
              hint: '01012345678',
              onChanged: (v) => s.update(() => s.guardHp = v),
            ),
          ),
          Btn(
            s.authPhase == 0 ? '인증번호 받기' : '인증번호 다시 받기',
            secondary: s.authPhase == 1,
            onTap: canSend(s) ? () => send(s) : null,
          ),
          if (s.authPhase == 1) ...[
            Field(
              '인증번호 6자리',
              Row(
                children: [
                  Expanded(
                    child: TextIn(
                      value: s.code,
                      keyboard: TextInputType.number,
                      maxLength: 6,
                      onChanged: (v) => s.update(() => s.code = v),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    fmtTime(s.timeLeft.clamp(0, 999)),
                    key: const Key('timer'),
                    style: TextStyle(
                      color: p.no,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            if (expired)
              InfoBox.text('입력 시간이 지났어요. 인증번호를 다시 받아 주세요.', color: p.no)
            else if (locked)
              InfoBox.text('입력 횟수를 넘었어요. 인증번호를 다시 받아 주세요.', color: p.no)
            else if (s.authMsg.isNotEmpty)
              InfoBox.text(s.authMsg, color: p.no)
            else
              const Muted('시연: 인증번호는 $demoCode 이에요'),
            Btn(
              '확인',
              onTap: s.code.length == 6 && !expired && !locked
                  ? () => verify(s)
                  : null,
            ),
          ],
        ],
      ],
    );
  }
}

// ── g5 서류 · 서명 ──
class GuardDocsScreen extends StatelessWidget {
  const GuardDocsScreen({super.key});

  static bool valid(AppState s) =>
      s.file.isNotEmpty && s.sign.any((stroke) => stroke.length > 1);

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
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
        const H2('가족관계증명서', margin: EdgeInsets.only(bottom: 10)),
        const Muted('최근 3개월 안에 발급한 서류를 올려 주세요. 주민등록번호 뒷자리는 가려 주세요.'),
        const SizedBox(height: 10),
        if (s.file.isEmpty)
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => s.update(() {
              s.file = '가족관계증명서_20261119.pdf';
              s.fileChecked = true;
            }),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.bd, width: 2),
              ),
              child: Column(
                children: [
                  Icon(Icons.upload_file, color: p.mu),
                  const SizedBox(height: 4),
                  const Muted('눌러서 파일 올리기 (PDF·JPG)'),
                  const Muted('시연: 예시 파일이 첨부돼요', size: 12),
                ],
              ),
            ),
          )
        else
          CardBox(
            margin: EdgeInsets.zero,
            child: Row(
              children: [
                Icon(Icons.description_outlined, color: p.pr),
                const SizedBox(width: 10),
                Expanded(child: Text(s.file)),
                TextButton(
                  onPressed: () => s.update(() {
                    s.file = '';
                    s.fileChecked = false;
                  }),
                  child: Text('삭제', style: TextStyle(color: p.no)),
                ),
              ],
            ),
          ),
        if (s.fileChecked)
          InfoBox.text(
            'AI 서류 확인: 보호자 이름(${s.gName.isEmpty ? '보호자' : s.gName})과 관계(${s.gRel})가 서류와 일치해요. 운영자가 한 번 더 확인해요.',
            color: p.ok,
          ),
        const H2('서명'),
        Row(
          children: [
            const Expanded(child: Muted('아래 칸에 서명해 주세요')),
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
