import 'package:flutter/material.dart';
import '../widgets/logo.dart';
import '../data.dart';
import '../nav.dart';
import '../services/backend.dart';
import '../state.dart';
import '../widgets/stay_row.dart';
import '../widgets/ui.dart';
import 'operator.dart';

final emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// 로그인 시도. 실패하면 오류 문구, 성공하면 null.
String? userLogin(AppState s, String email, String pw) {
  final u = s.users.where((u) => u.$2 == email.trim()).firstOrNull;
  if (u == null || u.$3 != pw) return '이메일 또는 비밀번호가 맞지 않아요';
  s.update(() => s.userEmail = u.$2);
  return null;
}

/// 한 로그인 폼으로 회원·운영자·관리자를 모두 받는다.
/// 성공하면 이동할 라우트(home · op-home · ad-home), 실패하면 null.
String? signIn(AppState s, String email, String pw) {
  if (userLogin(s, email, pw) == null) return 'home';
  return staffLogin(s, email, pw);
}

/// 로그인 (DB 모드면 Supabase, 아니면 시연 계정).
/// 성공하면 (갈 라우트, null), 실패하면 (null, 오류 문구).
Future<(String?, String?)> login(AppState s, String email, String pw) async {
  if (!s.online) {
    final r = signIn(s, email, pw);
    return r == null ? (null, '이메일 또는 비밀번호가 맞지 않아요') : (r, null);
  }
  try {
    await s.backend!.signIn(email, pw);
    return (await s.afterLogin(), null);
  } catch (e) {
    return (null, backendError(e));
  }
}

/// 가입 생년월일 확인 (YYYYMMDD). 문제가 있으면 오류 문구, 괜찮으면 null.
/// 만 14세 미만은 개인정보 수집에 법정대리인(보호자) 동의가 필요한데,
/// 앱에 그 절차가 아직 없어서 가입을 받지 않는다.
String? checkBirth(String birth, [DateTime? now]) {
  final a = ageOf(birth.trim(), now);
  if (a < 0) return '생년월일 8자리를 입력해 주세요 (예: 20090315)';
  if (a > 120) return '생년월일을 다시 확인해 주세요';
  if (a < 14) return '만 14세 미만은 보호자(법정대리인) 동의가 필요해서 지금은 가입할 수 없어요';
  return null;
}

/// 회원가입 후 자동 로그인. 실패하면 오류 문구, 성공하면 null.
Future<String?> register(
  AppState s,
  String name,
  String email,
  String pw,
  String pw2, {
  String birth = '',
}) async {
  if (!s.online) return userSignup(s, name, email, pw, pw2);
  if (name.trim().isEmpty) return '이름을 입력해 주세요';
  if (!emailRe.hasMatch(email.trim())) return '이메일 형식이 맞지 않아요';
  if (pw.length < 6) return '비밀번호는 6자 이상이어야 해요';
  if (pw != pw2) return '비밀번호가 서로 달라요';
  try {
    await s.backend!.signUp(name, email, pw, birth: birth.trim());
    await s.afterLogin();
    return null;
  } catch (e) {
    return backendError(e);
  }
}

const demoAccounts =
    '시연 계정\n회원: student@stay.check / 1234\n'
    '운영자: gyeongpo@mail.com / 1234\n관리자: $adminEmail / $adminPw';

/// 회원가입. 실패하면 오류 문구, 성공하면 null (자동 로그인).
String? userSignup(
  AppState s,
  String name,
  String email,
  String pw,
  String pw2,
) {
  if (name.trim().isEmpty) return '이름을 입력해 주세요';
  if (!emailRe.hasMatch(email.trim())) return '이메일 형식이 맞지 않아요';
  if (s.users.any((u) => u.$2 == email.trim())) return '이미 가입한 이메일이에요';
  if (pw.length < 4) return '비밀번호는 4자 이상이어야 해요';
  if (pw != pw2) return '비밀번호가 서로 달라요';
  s.update(() {
    s.users.add((name.trim(), email.trim(), pw));
    s.userEmail = email.trim();
  });
  return null;
}

/// '내 정보' 탭: 로그인 전에는 로그인 폼, 후에는 프로필.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  String email = '', pw = '', err = '';

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    if (s.userEmail != null) return const _Profile();
    return AppPage(
      top: const SizedBox.shrink(),
      bottom: const RoleTabs('u', 'login'),
      children: [
        const SizedBox(height: 32),

        const Center(child: Logo(width: 170)),

        const SizedBox(height: 36),

        const H1('로그인'),

        const SizedBox(height: 8),
        Field(
          '이메일',
          TextIn(
            value: email,
            keyboard: TextInputType.emailAddress,
            onChanged: (v) => setState(() => email = v),
          ),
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
          '로그인',
          onTap: email.isNotEmpty && pw.isNotEmpty
              ? () async {
                  final (r, e) = await login(s, email, pw);
                  if (!context.mounted) return;
                  setState(() => err = e ?? '');
                  if (r != null && r != 'home') go(context, r);
                }
              : null,
        ),
        if (!s.online) const Muted(demoAccounts, align: TextAlign.center),
        Btn('회원가입', secondary: true, onTap: () => go(context, 'signup')),
      ],
    );
  }
}

class _Profile extends StatelessWidget {
  const _Profile();

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final u = s.users.firstWhere((u) => u.$2 == s.userEmail);
    final favs = s.listed.where((x) => s.fav[x.id] == true).toList();
    return AppPage(
      top: const TopBar('내 정보'),
      bottom: const RoleTabs('u', 'login'),
      children: [
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${u.$1} 님',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Muted(u.$2),
            ],
          ),
        ),
        const H2('찜한 숙소'),
        if (favs.isEmpty)
          const Muted('하트를 눌러 숙소를 찜해 보세요.')
        else
          for (final x in favs) StayRow(x),

        const H2('바로가기'),

        ProfileMenuButton(
          icon: Icons.calendar_month_rounded,
          title: '내 예약',
          subtitle: '예약 내역을 확인하세요',
          badge: s.myReservations.isEmpty
              ? null
              : '${s.myReservations.length}건',
          onTap: () => go(context, 'my-bookings'),
        ),

        const SizedBox(height: 10),

        ProfileMenuButton(
          icon: Icons.assignment_outlined,
          title: '내 요청',
          subtitle: '숙소 요청 진행 상황 확인',
          onTap: () => go(context, 't-status'),
        ),

        const SizedBox(height: 10),

        ProfileMenuButton(
          icon: Icons.chat_bubble_outline_rounded,
          title: '내 문의',
          subtitle: '문의 내역과 답변 확인',
          onTap: () => go(context, 't-inq'),
        ),

        const SizedBox(height: 24),

        // 하단 보조 메뉴
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 8),
          leading: const Icon(Icons.logout_rounded, color: Color(0xFFAA7770)),
          title: const Text(
            '로그아웃',
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFFAA7770),
              fontWeight: FontWeight.w600,
            ),
          ),
          trailing: const Icon(Icons.chevron_right, color: Colors.grey),
          onTap: () {
            s.signOut();
            go(context, 'start');
          },
        ),

        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 8),
          leading: const Icon(
            Icons.restart_alt_rounded,
            color: Color(0xFF858B84),
          ),
          title: const Text(
            '(시연) 처음부터 다시',
            style: TextStyle(fontSize: 14, color: Color(0xFF858B84)),
          ),
          trailing: const Icon(Icons.chevron_right, color: Colors.grey),
          onTap: () {
            s.reset();
            go(context, 'home');
          },
        ),
      ],
    );
  }
}

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  String name = '', email = '', birth = '', pw = '', pw2 = '', err = '';
  bool terms = false;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.pal;
    return AppPage(
      top: const TopBar('회원가입', back: 'login'),
      children: [
        Field(
          '이름',
          TextIn(
            value: name,
            hint: '이름을 입력해주세요',
            onChanged: (v) => setState(() => name = v),
          ),
        ),
        Field(
          '생년월일 (8자리)',
          TextIn(
            value: birth,
            hint: 'ex: 20090315',
            keyboard: TextInputType.number,
            maxLength: 8,
            onChanged: (v) => setState(() => birth = v),
          ),
        ),
        Field(
          '이메일',
          TextIn(
            value: email,
            hint: 'example@mail.com',
            keyboard: TextInputType.emailAddress,
            onChanged: (v) => setState(() => email = v),
          ),
        ),
        Field(
          s.online ? '비밀번호 (6자 이상)' : '비밀번호 (4자 이상)',
          TextIn(
            value: pw,
            hint: '비밀번호를 입력해주세요',
            obscure: true,
            onChanged: (v) => setState(() => pw = v),
          ),
        ),
        Field(
          '비밀번호 확인',
          TextIn(
            value: pw2,
            hint: '비밀번호를 한 번 더 입력해주세요',
            obscure: true,
            onChanged: (v) => setState(() => pw2 = v),
          ),
        ),
        CheckLine(
          '(필수) 이용약관과 개인정보 처리방침에 동의해요',
          value: terms,
          onChanged: (v) => setState(() => terms = v),
        ),
        // 생년월일을 다 넣었고 만 14세 미만일 때만 안내한다.
        if (birth.length == 8 && ageOf(birth) >= 0 && ageOf(birth) < 14)
          InfoBox.text(
            '만 14세 미만은 개인정보 수집에 보호자(법정대리인) 동의가 필요해요. 지금은 가입할 수 없어요.',
            color: p.co,
          ),
        if (err.isNotEmpty) InfoBox.text(err, color: p.no),
        Btn(
          '가입하기',
          onTap: terms
              ? () async {
                  final be = checkBirth(birth);
                  if (be != null) {
                    setState(() => err = be);
                    return;
                  }
                  final e = await register(
                    s,
                    name,
                    email,
                    pw,
                    pw2,
                    birth: birth,
                  );
                  if (!context.mounted) return;
                  if (e == null) {
                    go(context, 'home');
                  } else {
                    setState(() => err = e);
                  }
                }
              : null,
        ),
      ],
    );
  }
}

/// 내 정보 화면의 바로가기 메뉴
class ProfileMenuButton extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? badge;
  final VoidCallback onTap;

  const ProfileMenuButton({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE8EBDD)),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: const Color(0xFFEDF4DC),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: const Color(0xFF526B40), size: 23),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF202722),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF858B84),
                      ),
                    ),
                  ],
                ),
              ),
              if (badge != null) ...[
                Text(
                  badge!,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF66834D),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFF9BA197),
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
