import 'package:flutter/material.dart';

import '../data.dart';
import '../nav.dart';
import '../state.dart';
import '../widgets/stay_row.dart';
import '../widgets/ui.dart';

final emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// 로그인 시도. 실패하면 오류 문구, 성공하면 null.
String? userLogin(AppState s, String email, String pw) {
  final u = s.users.where((u) => u.$2 == email.trim()).firstOrNull;
  if (u == null || u.$3 != pw) return '이메일 또는 비밀번호가 맞지 않아요';
  s.update(() => s.userEmail = u.$2);
  return null;
}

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
      top: const TopBar('내 정보'),
      bottom: const RoleTabs('u', 'login'),
      children: [
        const H1('로그인하고\n요청을 이어가세요'),
        const Muted('찜한 숙소와 동의서 진행 상태를 저장해요.', size: 15),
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
              ? () => setState(() => err = userLogin(s, email, pw) ?? '')
              : null,
        ),
        const Muted(
          '시연 계정: student@stay.check / 1234',
          align: TextAlign.center,
        ),
        Btn('회원가입', secondary: true, onTap: () => go(context, 'signup')),
        const SizedBox(height: 16),
        Center(
          child: TextButton(
            onPressed: () => go(context, 'staff-login'),
            child: Text(
              '숙소 운영자 · 관리자 로그인',
              style: TextStyle(
                color: p.tx,
                fontWeight: FontWeight.w700,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ),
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
    final favs = stays.where((x) => s.fav[x.id] == true).toList();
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
        Btn('내 요청', secondary: true, onTap: () => go(context, 't-status')),
        Btn('내 문의', secondary: true, onTap: () => go(context, 't-inq')),
        Btn(
          '로그아웃',
          secondary: true,
          onTap: () => s.update(() => s.userEmail = null),
        ),
        Btn(
          '(시연) 처음부터 다시',
          secondary: true,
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
  String name = '', email = '', pw = '', pw2 = '', err = '';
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
          '비밀번호 (4자 이상)',
          TextIn(
            value: pw,
            obscure: true,
            onChanged: (v) => setState(() => pw = v),
          ),
        ),
        Field(
          '비밀번호 확인',
          TextIn(
            value: pw2,
            obscure: true,
            onChanged: (v) => setState(() => pw2 = v),
          ),
        ),
        CheckLine(
          '(필수) 이용약관과 개인정보 처리방침에 동의해요',
          value: terms,
          onChanged: (v) => setState(() => terms = v),
        ),
        InfoBox.text('만 14세 미만은 보호자 동의 후 가입할 수 있어요.'),
        if (err.isNotEmpty) InfoBox.text(err, color: p.no),
        Btn(
          '가입하기',
          onTap: terms
              ? () {
                  final e = userSignup(s, name, email, pw, pw2);
                  if (e == null) {
                    go(context, 'login');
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
