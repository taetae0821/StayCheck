import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../nav.dart';
import '../state.dart';
import '../widgets/ui.dart';
import 'account.dart';

/// 앱 로고: 초록 사각형 안의 체크 표시.
class LogoMark extends StatelessWidget {
  final double size;
  const LogoMark({super.key, this.size = 72});

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/images/logo.svg',
      width: size * 2.5,
      fit: BoxFit.contain,
    );
  }
}

/// 로딩 화면: 로고를 띄우고 관광공사 사진 정보를 불러온 뒤 시작 화면으로 간다.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final a = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..forward();
  @override
  void initState() {
    super.initState();
    // loadTour가 상태를 알리므로 첫 화면을 그린 뒤 시작한다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _boot(context.s);
    });
  }

  Future<void> _boot(AppState s) async {
    // 최소 1.4초는 보여 주고, 사진 정보는 최대 4초까지만 기다린다.
    final r = await Future.wait([
      Future<void>.delayed(const Duration(milliseconds: 1400)),
      s.loadTour().timeout(const Duration(seconds: 4), onTimeout: () {}),
      // 저장된 로그인 세션이 있으면 바로 역할별 홈으로
      s.restoreSession().timeout(
        const Duration(seconds: 6),
        onTimeout: () => null,
      ),
    ]);
    if (!mounted) return;
    final route = r[2] as String?;
    go(context, route ?? (s.userEmail != null ? 'home' : 'start'));
  }

  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final fade = CurvedAnimation(parent: a, curve: Curves.easeOut);
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [p.grad0, p.bg],
          ),
        ),
        // 화면 너비 전체를 쓰게 해야 로고·문구가 가운데에 온다
        // (Column은 그냥 두면 내용 너비만큼 줄어들어 왼쪽에 붙는다).
        child: SafeArea(
          child: SizedBox(
            width: double.infinity,
            child: Column(
              children: [
                const Spacer(flex: 3),
                FadeTransition(
                  opacity: fade,
                  child: ScaleTransition(
                    scale: Tween(begin: .85, end: 1.0).animate(fade),
                    child: const LogoMark(size: 84),
                  ),
                ),
                const SizedBox(height: 20),
                FadeTransition(
                  opacity: fade,
                  child: Column(
                    children: [
                      Text(
                        '청소년도 안심하고 묵을 수 있는 숙소',
                        style: TextStyle(color: p.mu, fontSize: 14),
                      ),
                    ],
                  ),
                ),
                const Spacer(flex: 3),
                SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: p.pr,
                  ),
                ),
                const SizedBox(height: 12),
                Muted('숙소 정보를 불러오는 중', size: 12),
                const SizedBox(height: 36),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 시작 화면: 로그인(회원·운영자·관리자 공통) · 회원가입 · 둘러보기.
class StartScreen extends StatefulWidget {
  const StartScreen({super.key});

  @override
  State<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends State<StartScreen> {
  String email = '', pw = '', err = '';

  bool busy = false;

  Future<void> _login() async {
    setState(() => busy = true);
    final (r, e) = await login(context.s, email, pw);
    if (!mounted) return;
    setState(() {
      busy = false;
      err = e ?? '';
    });
    if (r != null) go(context, r);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return AppPage(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 28),
      children: [
        const Center(child: LogoMark(size: 64)),
        const SizedBox(height: 16),
        Muted(
          '청소년 숙박 가능 여부부터 보호자 동의까지\n한 번에 확인하세요',
          align: TextAlign.center,
          size: 14,
        ),
        const SizedBox(height: 28),
        Field(
          '이메일',
          TextIn(
            value: email,
            keyboard: TextInputType.emailAddress,
            onChanged: (v) => setState(() => email = v),
          ),
          first: true,
        ),
        Field(
          '비밀번호',
          TextIn(
            value: pw,
            obscure: true,
            onChanged: (v) => setState(() => pw = v),
          ),
        ),
        if (err.isNotEmpty) InfoBox.text(err, color: p.no),
        Btn(
          busy ? '로그인 중…' : '로그인',
          onTap: email.isNotEmpty && pw.isNotEmpty && !busy ? _login : null,
        ),
        if (!context.s.online)
          const Muted(demoAccounts, align: TextAlign.center),
        Btn('회원가입', secondary: true, onTap: () => go(context, 'signup')),
        Center(
          child: TextButton(
            onPressed: () => go(context, 'home'),
            child: Text(
              '로그인 없이 둘러보기',
              style: TextStyle(color: p.tx, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }
}
