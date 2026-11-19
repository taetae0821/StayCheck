import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:staycheck/data.dart';
import 'package:staycheck/main.dart';
import 'package:staycheck/routes.dart';
import 'package:staycheck/screens/admin.dart';
import 'package:staycheck/screens/account.dart';
import 'package:staycheck/screens/guardian.dart';
import 'package:staycheck/screens/op_inbox.dart';
import 'package:staycheck/screens/operator.dart';
import 'package:staycheck/screens/payment.dart';
import 'package:staycheck/state.dart';

void main() {
  testWidgets('앱이 홈 화면으로 시작한다', (tester) async {
    await tester.pumpWidget(StayCheckApp(state: AppState()));
    await tester.pumpAndSettle();
    expect(find.text('StayCheck'), findsOneWidget);
    expect(find.text('오늘의 추천 숙소'), findsOneWidget);
  });

  test('만 나이 계산', () {
    final now = DateTime(2026, 11, 19);
    expect(ageOf('20091119', now), 17);
    expect(ageOf('20091120', now), 16);
    expect(ageOf('2009111', now), -1);
  });

  testWidgets('검색하면 결과 4곳이 나오고 필터가 동작한다', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final s = AppState();
    await tester.pumpWidget(StayCheckApp(state: s));
    await tester.pumpAndSettle();
    await tester.tap(find.text('숙소 검색').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('숙소 검색하기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('숙소 검색하기'));
    await tester.pumpAndSettle();
    expect(find.text('검색 결과 4곳'), findsOneWidget);
    s.update(() => s.filter.remove(V.no));
    await tester.pumpAndSettle();
    expect(find.text('검색 결과 3곳'), findsOneWidget);
  });

  testWidgets('숙소 상세에서 인원 초과 객실은 동의서 버튼이 비활성화된다', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final s = AppState();
    await tester.pumpWidget(StayCheckApp(state: s));
    await tester.pumpAndSettle();
    await tester.tap(find.text('A펜션').first);
    await tester.pumpAndSettle();
    expect(find.text('객실 선택'), findsOneWidget);
    expect(s.canBook, isTrue);
    s.update(() => s.ppl = 7);
    await tester.pumpAndSettle();
    expect(s.canBook, isFalse);
    expect(find.textContaining('최대 6명까지예요'), findsOneWidget);
  });

  testWidgets('AI 문의를 만들어 보내면 내 문의에 보인다', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final s = AppState();
    await tester.pumpWidget(StayCheckApp(state: s));
    await tester.pumpAndSettle();
    await tester.tap(find.text('A펜션').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('AI 문의'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('메시지 만들기'));
    await tester.pumpAndSettle();
    expect(s.msg, contains('A펜션 담당자님'));
    await tester.tap(find.text('문의 보내기'));
    await tester.pumpAndSettle();
    expect(find.text('내 문의'), findsOneWidget);
    expect(s.inquiries.first.mine, isTrue);
    expect(find.text('답변 대기'), findsOneWidget);
  });

  testWidgets('동의서 링크를 만들면 진행 상태에 반영된다', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final s = AppState();
    await tester.pumpWidget(StayCheckApp(state: s));
    await tester.pumpAndSettle();
    await tester.tap(find.text('A펜션').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('동의서 링크 만들기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('동의서 링크 만들기'));
    await tester.pumpAndSettle();
    expect(s.linkMade, isTrue);
    await tester.tap(find.text('진행 상태 보기'));
    await tester.pumpAndSettle();
    expect(find.text('내 요청 · A펜션'), findsOneWidget);
    expect(find.text('완료'), findsOneWidget);
  });

  group('보호자 본인확인', () {
    test('보호자 나이·번호 검증', () {
      final s = AppState()
        ..guardBirth = '20100101'
        ..guardHp = '01012345678';
      expect(GuardAuthScreen.canSend(s), isFalse);
      s.guardBirth = '19800101';
      expect(GuardAuthScreen.canSend(s), isTrue);
    });

    test('틀린 번호 3회면 잠기고, 맞으면 인증된다', () {
      final s = AppState();
      GuardAuthScreen.send(s);
      for (var i = 0; i < 3; i++) {
        s.code = '000000';
        GuardAuthScreen.verify(s);
      }
      expect(s.authMsg, 'lock');
      s.code = demoCode;
      GuardAuthScreen.verify(s);
      expect(s.auth, isFalse);
      GuardAuthScreen.send(s);
      s.code = demoCode;
      GuardAuthScreen.verify(s);
      expect(s.auth, isTrue);
      s.dispose();
    });

    test('학생 정보 검증', () {
      final s = AppState()
        ..stName = '이학생'
        ..stBirth = '20000101'
        ..gName = '김보호'
        ..gPhone = '01012345678';
      expect(GuardInfoScreen.valid(s), isFalse);
      s.stBirth = '20090315';
      expect(GuardInfoScreen.valid(s), isTrue);
    });
  });

  test('결제 비밀번호: 111111은 실패, 그 외 6자리는 성공', () {
    final s = AppState();
    for (final d in '111111'.split('')) {
      pressPinKey(s, d);
    }
    expect(s.paid, isFalse);
    expect(s.pinMsg, 'fail');
    var done = false;
    for (final d in '123456'.split('')) {
      done = pressPinKey(s, d);
    }
    expect(done, isTrue);
    expect(s.paid, isTrue);
  });

  test('회원가입 검증과 로그인', () {
    final s = AppState();
    expect(userSignup(s, '', 'a@b.co', '1234', '1234'), isNotNull);
    expect(userSignup(s, '홍', 'bad', '1234', '1234'), isNotNull);
    expect(userSignup(s, '홍', 'student@stay.check', '1234', '1234'), isNotNull);
    expect(userSignup(s, '홍', 'a@b.co', '1234', '9999'), isNotNull);
    expect(userSignup(s, '홍', 'a@b.co', '1234', '1234'), isNull);
    expect(s.userEmail, 'a@b.co');
    s.userEmail = null;
    expect(userLogin(s, 'a@b.co', 'x'), isNotNull);
    expect(userLogin(s, 'a@b.co', '1234'), isNull);
  });

  test('운영자 로그인과 승인·반려', () {
    final s = AppState();
    expect(staffLogin(s, 'pension-a@mail.com', 'x'), isNull);
    expect(staffLogin(s, 'pension-a@mail.com', '1234'), 'op-home');
    expect(staffLogin(s, adminEmail, adminPw), 'ad-home');
    s.staff = 'pension-a@mail.com';
    s.submitted = true;
    expect(s.pendingRequests, 1);
    approveRequest(s);
    expect(s.appr, 1);
    expect(s.pendingRequests, 0);
    rejectRequest(s, ' 서류가 흐려요 ');
    expect(s.rejectReason, '서류가 흐려요');
  });

  test('운영자가 답변하면 문의 상태가 바뀐다', () {
    final s = AppState()..staff = 'pension-a@mail.com';
    expect(s.pendingInquiries, 1);
    answerInquiry(s, 2, ' 가능해요 ');
    expect(s.pendingInquiries, 0);
    expect(s.inquiries.firstWhere((x) => x.id == 2).reply, '가능해요');
  });

  test('관리자 운영자 계정 추가 검증', () {
    final s = AppState();
    expect(addOperator(s, '박', 'pension-a@mail.com', 'C펜션', '1234'), isNotNull);
    expect(addOperator(s, '박', 'bad', 'C펜션', '1234'), isNotNull);
    expect(addOperator(s, '박', 'c@mail.com', 'C펜션', '12'), isNotNull);
    final pw = tempPassword();
    expect(pw.length, 8);
    expect(addOperator(s, '박', 'c@mail.com', 'C펜션', pw), isNull);
    expect(staffLogin(s, 'c@mail.com', pw), 'op-home');
    expect(s.opStay, 'C펜션');
  });

  testWidgets('모든 라우트가 오류 없이 그려진다', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final s = AppState()
      ..submitted = true
      ..linkMade = true
      ..appr = 1;
    await tester.pumpWidget(StayCheckApp(state: s));
    await tester.pumpAndSettle();
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    for (final r in routes.keys) {
      nav.pushNamed(r);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: r);
    }
  });
}
