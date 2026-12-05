import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import 'package:staycheck/services/survey.dart';
import 'package:staycheck/services/tour_api.dart';
import 'package:staycheck/state.dart';
import 'package:staycheck/widgets/logo.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await StayDb.load();
    // 아래 시험들은 공공데이터만 기준으로 한다. 조사 데이터는 맨 끝 그룹에서 따로 본다.
    StayDb.clearSurvey();
  });

  group('공공데이터', () {
    test('CSV 파서는 따옴표 안의 쉼표를 한 칸으로 읽는다', () {
      final r = parseCsv('a,b,c\n1,"5,133.10","스미다, 강릉"\n');
      expect(r.length, 2);
      expect(r[1], ['1', '5,133.10', '스미다, 강릉']);
    });

    test('강릉시 숙박업 CSV: 영업 521곳 · 폐업 330곳', () {
      expect(stays.length, 521);
      expect(StayDb.closedCount, 330);
      final h = stayByName('경포비치호텔')!;
      expect(h.kind, '일반호텔');
      expect(h.western, 51);
      expect(h.korean, 17);
      expect(h.tel, '033-644-2277');
      expect(h.loc, '강릉시 강문동');
      expect(h.s, 40);
      expect(h.v, V.pe);
      expect(stays.every((x) => x.v == V.pe), isTrue);
    });

    test('정책이 없는 숙소는 추가 확인 필요, 점수는 공공데이터 항목만', () {
      final x = stays.firstWhere((s) => s.policy == null && s.roomCount > 0);
      expect(x.v, V.pe);
      expect(x.s, 40);
    });

    test('관광공사 응답 파싱: 목록·단건·빈 결과·오류', () {
      Map<String, dynamic> wrap(Object items) => {
        'response': {
          'header': {'resultCode': '0000', 'resultMsg': 'OK'},
          'body': {'items': items},
        },
      };
      expect(
        TourApi.parseItems(
          wrap({
            'item': [
              {'title': 'a'},
              {'title': 'b'},
            ],
          }),
        ).length,
        2,
      );
      expect(
        TourApi.parseItems(
          wrap({
            'item': {'title': 'a'},
          }),
        ).length,
        1,
      );
      expect(TourApi.parseItems(wrap('')), isEmpty);
      expect(
        () => TourApi.parseItems({
          'response': {
            'header': {'resultCode': '30', 'resultMsg': 'SERVICE KEY ERROR'},
          },
        }),
        throwsA(isA<TourApiException>()),
      );
      expect(
        () => TourApi.parseItems({
          'OpenAPI_ServiceResponse': {
            'cmmMsgHeader': {'returnAuthMsg': '등록되지 않은 서비스키'},
          },
        }),
        throwsA(
          isA<TourApiException>().having(
            (e) => e.message,
            'message',
            '등록되지 않은 서비스키',
          ),
        ),
      );
    });

    test('API 숙소: 중복은 CSV 기준, CSV에 없는 강릉 숙소만 추가', () {
      final h = stayByName('호텔야자 강릉역점')!;
      final csvTel = h.tel;
      final (dup, added) = mergeTourStays(StayDb.all, const [
        TourStay(
          contentId: '1',
          title: '호텔야자 강릉역점',
          addr: '강원특별자치도 강릉시 어딘가',
          tel: '010-9999-9999',
          image: 'http://tong.visitkorea.or.kr/a.jpg',
          cat3: 'B02010900',
        ),
        TourStay(
          contentId: '2',
          title: '서울 숙소',
          addr: '서울특별시 어딘가 1',
          tel: '',
          image: '',
          cat3: '',
        ),
        TourStay(
          contentId: '3',
          title: '강릉 새 펜션',
          addr: '강원특별자치도 강릉시 해안로 1',
          addr2: '(강문동)',
          tel: '033-000-1111',
          image: '',
          cat3: 'B02010700',
        ),
      ]);
      expect(dup, 1);
      expect(added, 1); // 서울 숙소는 제외
      expect(h.tel, csvTel); // 겹치면 CSV 데이터 그대로
      expect(h.source, 'csv');
      expect(h.image, 'https://tong.visitkorea.or.kr/a.jpg');
      StayDb.sort();
      final n = stayByName('강릉 새 펜션')!;
      expect(n.source, 'api');
      expect(n.type, '펜션');
      expect(n.loc, '강릉시 강문동');
      expect(n.v, V.pe);
      expect(stays.length, 522);
      StayDb.resetApi();
      expect(stays.length, 521);
      expect(h.image, isNull);
    });

    test('키가 없으면 API를 부르지 않는다', () async {
      final s = AppState(api: TourApi(key: ''));
      await s.loadTour();
      expect(s.apiStatus, 'off');
    });
  });

  testWidgets('앱이 홈 화면으로 시작한다', (tester) async {
    await tester.pumpWidget(StayCheckApp(state: AppState()));
    await tester.pumpAndSettle();
    expect(find.byType(Logo), findsOneWidget); // 로고는 SVG
    expect(find.text('오늘의 추천 숙소'), findsOneWidget);
  });

  test('만 나이 계산', () {
    final now = DateTime(2026, 11, 19);
    expect(ageOf('20091119', now), 17);
    expect(ageOf('20091120', now), 16);
    expect(ageOf('2009111', now), -1);
    expect(ageOf6('900101', now), 36);
    expect(ageOf6('100101', now), 16);
  });

  testWidgets('검색하면 강릉 숙소가 나오고 필터가 동작한다', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final s = AppState();
    await tester.pumpWidget(StayCheckApp(state: s));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('강릉 숙소 검색'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('전체 숙소 ${s.listed.length}곳 보기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('전체 숙소 ${s.listed.length}곳 보기'));
    await tester.pumpAndSettle();
    expect(find.text('검색 결과 ${s.listed.length}곳'), findsOneWidget);
    s.update(() => s.filter.remove(V.no));
    await tester.pumpAndSettle();
    expect(find.text('검색 결과 ${s.listed.length}곳'), findsOneWidget);
    s.update(() => s.filter = [V.ok]);
    await tester.pumpAndSettle();
    expect(find.text('조건에 맞는 숙소가 없어요'), findsOneWidget);
  });

  testWidgets('채팅: 학생이 동의서 링크를 보내고 보호자가 눌러 동의서를 연다', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final s = AppState()..linkMade = true;
    s.guests = ['김학생', '이친구', '박친구'];
    await tester.pumpWidget(StayCheckApp(state: s, initialRoute: 't-req'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('채팅으로 보호자에게 보내기'));
    await tester.tap(find.text('채팅으로 보호자에게 보내기'));
    await tester.pumpAndSettle();
    expect(s.linkSent, isTrue);
    expect(find.text('보호자 동의서'), findsOneWidget);
    // 글도 보낼 수 있다
    await tester.enterText(find.byType(TextField), '확인해 줘!');
    await tester.tap(find.byIcon(Icons.arrow_upward));
    await tester.pumpAndSettle();
    expect(find.text('확인해 줘!'), findsOneWidget);
    // 보호자 쪽으로 바꿔 링크 카드를 누르면 동의서가 열린다
    await tester.tap(find.text('(시연) 보호자로 보기'));
    await tester.pumpAndSettle();
    expect(s.chatAsGuardian, isTrue);
    await tester.tap(find.text('동의서 작성하기'));
    await tester.pumpAndSettle();
    expect(find.textContaining('숙박 동의를'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('검색어로 찾고, 결과 화면 필터 패널에서 내 조건을 바꾼다', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final s = AppState();
    await tester.pumpWidget(StayCheckApp(state: s));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('강릉 숙소 검색'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '펜션');
    await tester.tap(find.text('검색'));
    await tester.pumpAndSettle();
    expect(s.query, '펜션');
    expect(s.filtered, isNotEmpty);
    expect(s.filtered.length, lessThan(s.listed.length));
    expect(s.filtered.every(s.matchesQuery), isTrue);
    await tester.tap(find.text('필터'));
    await tester.pumpAndSettle();
    expect(find.text('학교급'), findsOneWidget); // 내 조건이 먼저 펼쳐져 있다
    await tester.tap(find.text('중학생'));
    await tester.pumpAndSettle();
    expect(s.lv, '중학생');
    expect(tester.takeException(), isNull);
  });

  testWidgets('인기 숙소 탭: 예약 수 + 찜 수 순 TOP 10, 찜하면 점수가 오른다', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final s = AppState();
    final top = s.top10;
    expect(top.length, 10);
    expect(top.any((x) => x.v == V.no), isFalse);
    for (var i = 1; i < top.length; i++) {
      expect(s.popScore(top[i - 1]) >= s.popScore(top[i]), isTrue);
    }
    final before = s.popScore(top.last);
    s.toggleFav(top.last.id);
    expect(s.popScore(top.last), before + 1);
    await tester.pumpWidget(StayCheckApp(state: s));
    await tester.pumpAndSettle();
    await tester.tap(find.text('인기 숙소'));
    await tester.pumpAndSettle();
    expect(find.text('인기 숙소 TOP 10'), findsOneWidget);
    expect(find.text('1'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('필터 패널: 유형 여러 개·예산 구간·칩으로 지우기·초기화', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final s = AppState()..searched = true;
    final all = s.filtered.length;
    await tester.pumpWidget(StayCheckApp(state: s, initialRoute: 'results'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('필터'));
    await tester.pumpAndSettle();
    expect(find.text('$all곳 보기'), findsOneWidget);
    // 숙소 유형 구역을 펴고 호텔·펜션을 함께 고른다
    await tester.tap(find.text('숙소 유형'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('호텔').last);
    await tester.tap(find.text('펜션').last);
    await tester.pumpAndSettle();
    expect(s.kinds, {'호텔', '펜션'});
    final both = s.filtered.length;
    expect(s.filtered.every((x) => x.type == '호텔' || x.type == '펜션'), isTrue);
    expect(find.text('$both곳 보기'), findsOneWidget);
    // 예산 구간: 1인 1박 2만~3만원
    s.update(() {
      s.budLo = 20000;
      s.budHi = 30000;
    });
    await tester.pumpAndSettle();
    expect(
      s.filtered.every((x) {
        final per = x.price / s.ppl;
        return per >= 20000 && per <= 30000;
      }),
      isTrue,
    );
    expect(s.filterCount, 3);
    // 위쪽 칩의 × 로 펜션만 지운다
    await tester.tap(find.bySemanticsLabel('펜션 필터 지우기'));
    await tester.pumpAndSettle();
    expect(s.kinds, {'호텔'});
    await tester.tap(find.text('초기화'));
    await tester.pumpAndSettle();
    expect(s.filterCount, 0);
    expect(s.filtered.length, all);
    expect(tester.takeException(), isNull);
  });

  testWidgets('숙소 상세에서 인원 초과 객실은 동의서 버튼이 비활성화된다', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final s = AppState();
    await tester.pumpWidget(StayCheckApp(state: s));
    await tester.pumpAndSettle();
    await tester.tap(find.text('경포비치호텔').first);
    await tester.pumpAndSettle();
    expect(find.text('객실 선택'), findsOneWidget);
    // 정책을 아직 모르는 숙소(추가 확인 필요)도 요청은 보낼 수 있다
    expect(s.stay.v, V.pe);
    expect(s.canBook, isTrue);
    s.staff = 'gyeongpo@mail.com';
    expect(savePolicy(s), isNull);
    await tester.pumpAndSettle();
    expect(s.stay.v, V.co);
    expect(s.canBook, isTrue);
    // 조건 검색 전에는 몇 명인지 모르니 인원 초과를 따지지 않는다.
    s.update(() => s.ppl = 7);
    await tester.pumpAndSettle();
    expect(s.canBook, isTrue);
    expect(find.text('인원 초과'), findsNothing);
    expect(find.textContaining('명까지예요'), findsNothing);
    // 조건 검색에서 7명으로 정하면 인원 초과
    s.update(() => s.pplSet = true);
    await tester.pumpAndSettle();
    expect(s.canBook, isFalse);
    expect(find.textContaining('명까지예요'), findsOneWidget);
  });

  testWidgets('AI 문의를 만들어 보내면 내 문의에 보인다', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final s = AppState();
    await tester.pumpWidget(StayCheckApp(state: s));
    await tester.pumpAndSettle();
    await tester.tap(find.text('경포비치호텔').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('AI 문의'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('앱으로 보내기'));
    await tester.pumpAndSettle();
    expect(find.text('내 문의'), findsOneWidget);
    expect(s.inquiries.first.mine, isTrue);
    expect(s.inquiries.first.text, contains('경포비치호텔 담당자님'));
    expect(find.text('답변 대기'), findsOneWidget);
  });

  testWidgets('동의서 링크를 만들면 진행 상태에 반영된다', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final s = AppState();
    await tester.pumpWidget(StayCheckApp(state: s));
    await tester.pumpAndSettle();
    s.staff = 'gyeongpo@mail.com';
    savePolicy(s);
    await tester.tap(find.text('경포비치호텔').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('동의서 링크 만들기'));
    await tester.pumpAndSettle();
    // 투숙객 이름을 다 넣어야 링크를 만들 수 있다
    expect(find.text('투숙객 이름'), findsOneWidget);
    await tester.ensureVisible(find.text('동의서 링크 만들기'));
    await tester.tap(find.text('동의서 링크 만들기'));
    await tester.pumpAndSettle();
    expect(s.linkMade, isFalse);
    s.update(() => s.guests = ['이학생', '김친구', '박친구']);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('동의서 링크 만들기'));
    await tester.tap(find.text('동의서 링크 만들기'));
    await tester.pumpAndSettle();
    expect(s.linkMade, isTrue);
    await tester.tap(find.text('진행 상태 보기'));
    await tester.pumpAndSettle();
    expect(find.textContaining('경포비치호텔', findRichText: true), findsWidgets);
    expect(find.text('완료'), findsOneWidget);
  });

  group('보호자 본인확인', () {
    test('보호자 나이·번호 검증', () {
      final s = AppState()
        ..guardBirth = '100101'
        ..guardHp = '01012345678';
      expect(GuardAuthScreen.canSend(s), isFalse);
      s.guardBirth = '800101';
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
    expect(staffLogin(s, 'gyeongpo@mail.com', 'x'), isNull);
    expect(staffLogin(s, 'gyeongpo@mail.com', '1234'), 'op-home');
    expect(staffLogin(s, adminEmail, adminPw), 'ad-home');
    s.staff = 'gyeongpo@mail.com';
    s.submitted = true;
    expect(s.pendingRequests, 1);
    approveRequest(s);
    expect(s.appr, 1);
    expect(s.pendingRequests, 0);
    rejectRequest(s, ' 서류가 흐려요 ');
    expect(s.rejectReason, '서류가 흐려요');
  });

  test('운영자가 정책을 저장해야 판정이 바뀐다', () {
    final s = AppState()..staff = 'yaja@mail.com';
    final st = stayByName('호텔야자 강릉역점')!;
    expect(st.v, V.pe);
    s.policy.esc = '필수';
    expect(savePolicy(s), isNull);
    expect(st.v, V.no);
    s.policy.esc = '불필요';
    savePolicy(s);
    expect(st.v, V.ok);
    expect(st.s, 100);
    expect(stays.first, st); // 정책 숙소가 먼저
    s.policy.base = '9';
    expect(savePolicy(s), isNotNull);
    AppState();
    expect(st.v, V.pe); // 새 상태에서는 다시 공공데이터 기준
  });

  test('운영자가 답변하면 문의 상태가 바뀐다', () {
    final s = AppState()..staff = 'gyeongpo@mail.com';
    expect(s.pendingInquiries, 1);
    answerInquiry(s, 2, ' 가능해요 ');
    expect(s.pendingInquiries, 0);
    expect(s.inquiries.firstWhere((x) => x.id == 2).reply, '가능해요');
  });

  test('관리자 운영자 계정 추가 검증', () {
    final s = AppState();
    expect(
      addOperator(s, '박', 'gyeongpo@mail.com', '호텔야자 강릉역점', '1234'),
      isNotNull,
    );
    expect(addOperator(s, '박', 'bad', '호텔야자 강릉역점', '1234'), isNotNull);
    expect(addOperator(s, '박', 'c@mail.com', '호텔야자 강릉역점', '12'), isNotNull);
    final pw = tempPassword();
    expect(pw.length, 8);
    expect(addOperator(s, '박', 'c@mail.com', '호텔야자 강릉역점', pw), isNull);
    expect(staffLogin(s, 'c@mail.com', pw), 'op-home');
    expect(s.opStay, '호텔야자 강릉역점');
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
  testWidgets('로딩 화면 → 시작 화면 → 로그인하면 홈', (tester) async {
    final s = AppState();
    await tester.pumpWidget(StayCheckApp(state: s, initialRoute: 'splash'));
    expect(find.text('숙소 정보를 불러오는 중'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('로그인 없이 둘러보기'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), 'student@stay.check');
    await tester.enterText(find.byType(TextField).at(1), '1234');
    await tester.pump();
    await tester.tap(find.text('로그인'));
    await tester.pumpAndSettle();
    expect(s.userEmail, 'student@stay.check');
    expect(find.text('오늘의 추천 숙소'), findsOneWidget);
  });
  test('한 로그인으로 회원·운영자·관리자를 구분한다', () {
    final s = AppState();
    expect(signIn(s, 'student@stay.check', '1234'), 'home');
    expect(signIn(s, 'gyeongpo@mail.com', '1234'), 'op-home');
    expect(signIn(s, adminEmail, adminPw), 'ad-home');
    expect(signIn(s, 'gyeongpo@mail.com', 'x'), isNull);
  });
  group('숙소데이터 조사', () {
    late String text;
    setUpAll(() async {
      text = await rootBundle.loadString(surveyAsset);
      StayDb.loadSurvey(text);
    });
    tearDownAll(StayDb.clearSurvey);

    test('274곳을 읽고 공공데이터 숙소와 맞춘다', () {
      final rows = parseSurvey(text);
      expect(rows.length, 274);
      expect(StayDb.surveyMatched + StayDb.surveyAdded, 274);
      expect(StayDb.surveyMatched, greaterThanOrEqualTo(270));
      expect(surveyPolicies.length, greaterThanOrEqualTo(270));
    });

    test('판정·서류·최대 인원이 정책으로 들어간다', () {
      final h = stayByName('경포비치호텔')!;
      expect(h.v, V.co);
      expect(h.policy!.source, 'survey');
      expect(h.policy!.requiredDocs, ['보호자 동의서', '신분증']);
      expect(h.policy!.maxPeople, 2);
      expect(h.policy!.checked, '11.18');
      expect(h.r, contains('보호자 통화 확인'));
      expect(stayByName('씨마크호텔')!.v, V.ok);
      expect(stayByName('호텔 이스트나인')!.v, V.no);
    });

    test('최대 인원을 넘으면 객실 분리 투숙이 되는 숙소만 객실을 나눈다', () {
      final s = AppState()..pplSet = true;
      // 경포비치호텔: 객실당 최대 2명, 객실 분리 단체 투숙 X
      s.cur = stayByName('경포비치호텔')!.id;
      s.ppl = 2;
      expect(s.roomsNeeded, 1);
      expect(s.canBook, isTrue);
      s.ppl = 3;
      expect(s.roomsNeeded, isNull);
      expect(s.canBook, isFalse);
      // 씨마크호텔: 객실당 최대 3명, 객실 분리 단체 투숙 O
      s.cur = stayByName('씨마크호텔')!.id;
      s.ppl = 4;
      expect(s.roomsNeeded, 2);
      expect(s.canBook, isTrue);
      expect(s.price, won(s.room.price * 2));
    });

    test('운영자가 저장한 정책이 조사 결과보다 우선한다', () {
      final s = AppState();
      s.staff = 'gyeongpo@mail.com';
      savePolicy(s);
      expect(stayByName('경포비치호텔')!.policy!.source, 'operator');
      policies.clear();
      expect(stayByName('경포비치호텔')!.policy!.source, 'survey');
    });
  });
  testWidgets('저장 오류 알림이 떠도 화면을 누를 수 있고 닫을 수 있다', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final s = AppState()..syncError = 'DB 테이블이 없어요.';
    await tester.pumpWidget(StayCheckApp(state: s));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('경포비치호텔').first);
    await tester.pumpAndSettle();
    expect(find.text('객실 선택'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    expect(s.syncError, isEmpty);
  });
  test('가입 생년월일: 형식 확인, 만 14세 미만은 가입 불가', () {
    final now = DateTime(2026, 12, 2);
    expect(checkBirth('2009031', now), isNotNull); // 7자리
    expect(checkBirth('20091340', now), isNotNull); // 없는 날짜
    expect(checkBirth('20121203', now), contains('14세 미만')); // 만 13세
    expect(checkBirth('20121202', now), isNull); // 오늘 만 14세
    expect(checkBirth('20090315', now), isNull);
  });
  test('운영자 숙소 등록 → 관리자 알림 → 승인하면 공개, 반려하면 사유', () async {
    final s = AppState()..staff = 'gyeongpo@mail.com';
    final waiting0 = s.pendingStayRequests; // 시연 요청 1건
    expect(waiting0, 1);
    expect(s.opStayNames, ['경포비치호텔']);
    expect(
      await s.registerStay(
        name: '',
        type: '펜션',
        address: '강릉시',
        tel: '',
        rooms: 3,
      ),
      isNotNull,
    );
    expect(
      await s.registerStay(
        name: '바다향기펜션',
        type: '펜션',
        address: '강원특별자치도 강릉시 사천면 해안로 200',
        tel: '033-123-4567',
        rooms: 5,
      ),
      isNull,
    );
    // 승인 전: 관리자 알림만 늘고, 학생 목록·내 숙소에는 없다
    expect(s.pendingStayRequests, waiting0 + 1);
    expect(stayByName('바다향기펜션'), isNull);
    expect(s.opStayNames, ['경포비치호텔']);
    expect(s.myStayRequests.first.statusLabel, '승인 대기');
    // 같은 숙소를 또 요청할 수 없다
    expect(
      await s.registerStay(
        name: '바다향기펜션',
        type: '펜션',
        address: 'x',
        tel: '',
        rooms: 1,
      ),
      isNotNull,
    );
    // 관리자 승인
    final req = s.myStayRequests.first;
    s.staff = 'admin';
    expect(
      await s.reviewStayRequest(req, approve: false),
      isNotNull,
    ); // 사유 없이 반려 불가
    expect(await s.reviewStayRequest(req, approve: true), isNull);
    expect(s.pendingStayRequests, waiting0);
    final st = stayByName('바다향기펜션')!;
    expect(st.type, '펜션');
    expect(s.listed.contains(st), isTrue);
    s.staff = 'gyeongpo@mail.com';
    expect(s.opStayNames, ['경포비치호텔', '바다향기펜션']);
    // 공공데이터에 이미 있는 숙소는 새로 만들지 않고 연결 요청, 반려하면 사유가 남는다
    expect(
      await s.registerStay(
        name: '호텔 이스트나인',
        type: '호텔',
        address: '강릉시',
        tel: '',
        rooms: 10,
      ),
      isNull,
    );
    final claim = s.myStayRequests.first;
    expect(claim.claim, '호텔 이스트나인');
    s.staff = 'admin';
    expect(
      await s.reviewStayRequest(claim, approve: false, reason: '사업자 확인 불가'),
      isNull,
    );
    expect(claim.statusLabel, '반려됨');
    expect(claim.reason, '사업자 확인 불가');
    s.reset();
    policies.clear();
  });

  testWidgets('운영자 숙소 화면: 정책 수정과 문의 탭', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final s = AppState()..staff = 'gyeongpo@mail.com';
    await tester.pumpWidget(StayCheckApp(state: s, initialRoute: 'op-home'));
    await tester.pumpAndSettle();
    expect(find.text('숙소 등록'), findsOneWidget);
    await tester.tap(find.text('경포비치호텔'));
    await tester.pumpAndSettle();
    expect(find.text('정책 저장'), findsOneWidget);
    await tester.tap(find.textContaining('문의').first);
    await tester.pumpAndSettle();
    expect(find.text('답변 대기'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
  test('결제가 끝나면 예약이 생기고 회원·운영자 모두 볼 수 있다', () {
    final s = AppState()..userEmail = 'student@stay.check';
    final demo = s.reservationsFor(featuredName).length; // 시연 예약
    s.cur = stayByName(featuredName)!.id;
    s.ppl = 2;
    s.nights = 2;
    s.checkIn = DateTime(2030, 1, 10);
    s.fitGuests();
    expect(s.guests, ['이학생', '']);
    s.guests[1] = '김친구';
    for (final d in '123456'.split('')) {
      pressPinKey(s, d);
    }
    expect(s.paid, isTrue);
    expect(s.myReservations.length, 1);
    final r = s.myReservations.first;
    expect(r.dates, '01.10 ~ 01.12 (2박)');
    expect(r.guests, ['이학생', '김친구']);
    expect(r.people, 2);
    // 운영자: 내 숙소 예약에 손님 이름·인원이 보인다
    expect(s.reservationsFor(featuredName).length, demo + 1);
    s.staff = 'gyeongpo@mail.com';
    s.userEmail = null;
    expect(s.myReservations, isEmpty); // 운영자는 회원 예약 목록이 아니다
  });

  testWidgets('운영자 숙소 화면 예약 탭: 날짜·투숙객·인원', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final s = AppState()
      ..staff = 'gyeongpo@mail.com'
      ..opCur = featuredName;
    await tester.pumpWidget(StayCheckApp(state: s, initialRoute: 'op-stay'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('예약 2'));
    await tester.pumpAndSettle();
    expect(find.text('박민준, 최서연'), findsOneWidget);
    expect(find.text('2명'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('회원 내 예약 화면', (tester) async {
    final s = AppState()..userEmail = 'student@stay.check';
    s.book();
    await tester.pumpWidget(
      StayCheckApp(state: s, initialRoute: 'my-bookings'),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('다가오는 예약'), findsOneWidget);
    expect(find.text(featuredName), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('운영자가 없는 숙소도 앱으로 예약하고, 청소년 불가 숙소만 막힌다', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final s = AppState();
    final free = stays.firstWhere((x) => !s.hasOperator(x) && x.v != V.no);
    s.cur = free.id;
    expect(s.canBook, isTrue);
    // 운영자가 없는 숙소 요청은 운영팀(시연: 아무 운영자 계정)이 승인한다
    s.submitted = true;
    s.staff = 'gyeongpo@mail.com';
    expect(s.hasRequestForOp, isTrue);
    s.submitted = false;
    await tester.pumpWidget(StayCheckApp(state: s, initialRoute: 'detail'));
    await tester.pumpAndSettle();
    expect(find.text('동의서 링크 만들기'), findsOneWidget);
    expect(tester.takeException(), isNull);
    final no = stays.where((x) => x.v == V.no).firstOrNull;
    if (no != null) {
      s.cur = no.id;
      expect(s.canBook, isFalse);
    }
  });
  testWidgets('관리자: 운영자 계정 + 버튼으로 새 계정 화면을 열고 만든다', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final s = AppState()..staff = 'admin';
    final before = s.accounts.length;
    await tester.pumpWidget(StayCheckApp(state: s, initialRoute: 'ad-acc'));
    await tester.pumpAndSettle();
    expect(find.text('계정 만들기'), findsNothing); // 목록 화면에는 입력 칸이 없다
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    expect(find.text('새 운영자 계정', findRichText: true), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), '테스트');
    await tester.enterText(find.byType(TextField).at(1), 'new@stay.check');
    await tester.enterText(find.byType(TextField).at(2), 'abcd1234');
    await tester.pump();
    await tester.ensureVisible(find.text('계정 만들기'));
    await tester.tap(find.text('계정 만들기'));
    await tester.pumpAndSettle();
    expect(s.accounts.length, before + 1);
    expect(find.textContaining('new@stay.check 계정을 만들었어요'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('관리자: 대시보드 알림 → 등록 요청 화면에서 승인', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final s = AppState()..staff = 'admin';
    await tester.pumpWidget(StayCheckApp(state: s, initialRoute: 'ad-home'));
    await tester.pumpAndSettle();
    expect(find.textContaining('새 숙소 등록 요청 1건'), findsOneWidget);
    expect(find.text('1'), findsWidgets); // 탭 배지
    await tester.tap(find.textContaining('새 숙소 등록 요청'));
    await tester.pumpAndSettle();
    expect(find.text('솔바람펜션'), findsOneWidget);
    expect(find.textContaining('이사장'), findsOneWidget); // 요청자
    await tester.tap(find.text('승인'));
    await tester.pumpAndSettle();
    expect(s.pendingStayRequests, 0);
    expect(stayByName('솔바람펜션'), isNotNull);
    expect(tester.takeException(), isNull);
    s.reset();
  });
  testWidgets('문의: 더 궁금한 점을 적고 AI 정리 (키 없으면 기본 문구), 관리자 문의함에 보인다', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final s = AppState();
    // 사장님이 없는 숙소에 문의한다
    final st = s.listed.firstWhere((x) => !s.hasOperator(x) && x.v != V.no);
    s.cur = st.id;
    await tester.pumpWidget(StayCheckApp(state: s, initialRoute: 'inquiry'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField).first,
      '저녁에 바비큐 그릴을 쓸 수 있나요?',
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('그리고 저녁에 바비큐'), findsOneWidget);
    await tester.tap(find.text('AI로 문의 글 정리하기'));
    await tester.pumpAndSettle();
    expect(s.aiDraft, isNull); // 시험 환경엔 키가 없다
    expect(find.text('AI 키가 등록되지 않아 기본 문구를 보여 드려요'), findsOneWidget);
    await tester.tap(find.text('앱으로 보내기'));
    await tester.pumpAndSettle();
    expect(s.inquiries.first.n, st.n);
    expect(s.inquiries.first.text, contains('바비큐'));
    // 관리자 문의함
    s.staff = 'admin';
    await tester.pumpWidget(const SizedBox()); // 앱을 새로 띄운다
    await tester.pumpWidget(StayCheckApp(state: s, initialRoute: 'ad-inq'));
    await tester.pumpAndSettle();
    expect(find.textContaining(st.n), findsWidgets);
    expect(find.text('운영팀 답변'), findsWidgets);
    await tester.tap(find.textContaining(st.n).first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '네, 밤 10시까지 쓸 수 있어요.');
    await tester.pumpAndSettle();
    await tester.tap(find.text('답변 보내기'));
    await tester.pumpAndSettle();
    expect(s.inquiries.first.answered, isTrue);
    expect(tester.takeException(), isNull);
    s.reset();
  });

  test('학생 앱에는 모든 숙소가 보이고, 새 숙소를 승인하면 늘어난다', () async {
    final s = AppState()..staff = 'admin';
    final before = s.listed.length;
    expect(before, stays.length);
    expect(before, greaterThan(demoOperators.length));
    await s.reviewStayRequest(s.stayRequests.first, approve: true);
    expect(s.listed.length, before + 1);
    expect(s.listed.any((x) => x.n == '솔바람펜션'), isTrue);
    s.reset();
  });
  test('운영자 숙소끼리는 AI 사진이 겹치지 않고, 숙소마다 대표+방 2장+욕실 1장', () {
    final s = AppState();
    // 사진이 모자라 모든 숙소가 다를 수는 없으니, 먼저 나눠 받는 운영자 숙소끼리 본다
    final ops = s.listed.where(s.hasOperator).toList();
    expect(ops.length, demoOperators.length);
    // 대표 사진은 서로 다르고, 방 사진은 rooms/ 사진을 다 쓰기 전에는 겹치지 않는다
    final mains = [for (final x in ops) x.aiPhoto];
    final rooms = [for (final x in ops) ...x.aiRooms];
    expect(ops.every((x) => x.aiGallery.length == 4), isTrue);
    // 욕실 사진은 숙소마다 1장, bathrooms/ 사진을 다 쓰기 전에는 겹치지 않는다
    final baths = [for (final x in ops) x.aiBath];
    expect(baths.toSet().length, bathPhotos.length.clamp(0, baths.length));
    expect(mains.toSet().length, mains.length);
    final enough = roomPhotos.length >= rooms.length;
    expect(rooms.toSet().length, enough ? rooms.length : roomPhotos.length);
  });
}
