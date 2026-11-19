import 'dart:async';

import 'package:flutter/widgets.dart';

import 'data.dart';

class Inquiry {
  final int id;
  final bool mine, ai, edited;
  final String stay, n, room, text, d;
  bool answered;
  String reply;
  Inquiry({
    required this.id,
    required this.mine,
    required this.stay,
    required this.n,
    required this.room,
    required this.text,
    required this.ai,
    required this.edited,
    required this.answered,
    required this.reply,
    required this.d,
  });
}

class OpAccount {
  String name, email, stay, pw;
  OpAccount(this.name, this.email, this.stay, this.pw);
}

class Policy {
  String esc, base, max, pay;
  List<String> lvs, docs;
  Policy({
    required this.esc,
    required this.lvs,
    required this.docs,
    required this.base,
    required this.max,
    required this.pay,
  });
}

/// 목업의 전역 상태 `S` (fresh())를 옮긴 앱 상태.
class AppState extends ChangeNotifier {
  AppState() {
    _init();
  }

  // ── 탐색 ──
  late bool searched;
  late String cat;
  late Map<String, bool> fav;
  late Map<String, int> roomSel;
  late String cur;

  // ── 검색 조건 ──
  late String loc, lv, esc, doc, bud;
  late int ppl;
  late List<String> fac;
  late List<V> filter;
  late bool filterOpen;

  // ── 문의 ──
  late List<Inquiry> inquiries;
  late List<bool> qs;
  late bool gen, edited;
  late String msg, baseMsg;

  // ── 동의서 · 승인 · 결제 ──
  late bool linkMade;
  late String stName, stBirth, stLevel, gName, gRel, gPhone;
  late List<bool> agree; // 보호자 동의 항목
  late String tel, guardBirth, guardHp, code, authMsg;
  late int authPhase; // 0 입력, 1 인증번호 발송, 2 완료
  late int timeLeft, tries;
  late bool auth;
  late String file;
  late bool fileChecked;
  late List<List<Offset?>> sign;
  late bool submitted;
  late int appr; // 0 대기, 1 승인, 2 반려
  late String rejectReason;
  late List<bool> opChecks;
  late bool paid;
  late String pay, pin, pinMsg;
  late List<bool> payChecks;

  // ── 사용자 계정 ──
  late List<(String name, String email, String pw)> users;
  String? userEmail;

  // ── 운영자 · 관리자 ──
  late String? staff; // 로그인한 운영자 이메일 또는 'admin'
  late String reqTab;
  late Policy policy;
  late String policySaved;
  late List<OpAccount> accounts;

  Timer? _timer;

  void _init() {
    searched = false;
    cat = '전체';
    fav = {};
    roomSel = {};
    cur = 'a';

    loc = '가평군';
    ppl = 3;
    lv = '고등학생';
    esc = '아니오';
    doc = '준비 가능';
    bud = '80,000';
    fac = ['수영장'];
    filter = [...V.values];
    filterOpen = false;

    inquiries = [
      Inquiry(
        id: 2,
        mine: false,
        stay: 'a',
        n: 'A펜션',
        room: '복층 스위트',
        text:
            '안녕하세요, A펜션 담당자님. 11월 25일 고등학생 4명이 보호자 없이 1박 숙박이 가능한지 문의드립니다. 취소·환불 규정도 알려 주세요.',
        ai: true,
        edited: false,
        answered: false,
        reply: '',
        d: '11.18',
      ),
      Inquiry(
        id: 1,
        mine: false,
        stay: 'a',
        n: 'A펜션',
        room: '별채 온돌룸',
        text: '안녕하세요. 고등학생 3명 보호자 없이 숙박 가능한가요?',
        ai: false,
        edited: false,
        answered: true,
        reply: '보호자 동의서와 신분증 사본을 제출하시면 가능해요.',
        d: '11.17',
      ),
    ];
    qs = [true, true, false];
    gen = false;
    edited = false;
    msg = '';
    baseMsg = '';

    linkMade = false;
    stName = '';
    stBirth = '';
    stLevel = '고등학생';
    gName = '';
    gRel = '모';
    gPhone = '';
    agree = [false, false, false, false];
    tel = 'KT';
    guardBirth = '';
    guardHp = '';
    code = '';
    authMsg = '';
    authPhase = 0;
    timeLeft = 180;
    tries = 3;
    auth = false;
    file = '';
    fileChecked = false;
    sign = [];
    submitted = false;
    appr = 0;
    rejectReason = '';
    opChecks = [false, false];
    paid = false;
    pay = '간편결제';
    pin = '';
    pinMsg = '';
    payChecks = [false, false, false];

    users = [('이학생', 'student@stay.check', '1234')];
    userEmail = null;

    staff = null;
    reqTab = '승인 대기';
    policy = Policy(
      esc: '조건부',
      lvs: ['고등학생'],
      docs: ['동의서', '신분증 사본'],
      base: '6',
      max: '6',
      pay: '전액 선결제',
    );
    policySaved = '';
    accounts = [
      OpAccount('김사장', 'pension-a@mail.com', 'A펜션', '1234'),
      OpAccount('이사장', 'pension-d@mail.com', 'D풀빌라', '1234'),
    ];
  }

  /// 상태를 바꾸고 화면을 다시 그린다 (목업의 route(1)).
  void update([VoidCallback? f]) {
    f?.call();
    notifyListeners();
  }

  void reset() {
    _timer?.cancel();
    _init();
    notifyListeners();
  }

  Stay get stay => stayById(cur);
  int get roomIdx => roomSel[cur] ?? 0;
  Room get room => rooms[cur]![roomIdx];

  /// 선택한 객실 기준 1박 요금.
  String get price => room.p;

  bool get canBook => (stay.v == V.ok || stay.v == V.co) && ppl <= room.m;

  List<Stay> get filtered => stays.where((s) => filter.contains(s.v)).toList();

  // ── 보호자 본인확인 타이머 ──
  void startAuthTimer() {
    _timer?.cancel();
    timeLeft = 180;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      timeLeft--;
      if (timeLeft <= 0) t.cancel();
      notifyListeners();
    });
  }

  void stopAuthTimer() => _timer?.cancel();

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  static AppState of(BuildContext c) =>
      c.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

extension AppCtx on BuildContext {
  AppState get s => AppScope.of(this);
}
