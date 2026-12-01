import 'dart:async';

import 'package:flutter/widgets.dart';

import 'data.dart';
import 'services/tour_api.dart';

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
  AppState({TourApi? api}) : api = api ?? TourApi() {
    _init();
  }

  // ── 탐색 ──
  late bool searched;
  late String cat;
  late Map<String, bool> fav;
  late Map<String, int> roomSel;
  late String cur;

  // ── 검색 조건 ──
  late String loc, kind, lv, esc, doc, bud;
  late int shown; // 검색 결과에 보여 줄 개수
  late int ppl;
  late List<String> fac;
  late List<V> filter;
  late bool filterOpen;

  // ── 문의 ──
  late List<Inquiry> inquiries;
  late List<bool> qs;
  late String qOther; // '기타' 질문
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

  // ── 공공데이터 API (한국관광공사) ──
  final TourApi api;
  String apiStatus = 'idle'; // idle, off, loading, ok, error
  String apiMsg = '';
  int apiMatched = 0;

  Timer? _timer;

  void _init() {
    policies.clear(); // 판정은 운영자가 정책을 저장해야 바뀐다
    StayDb.sort();
    searched = false;
    cat = '전체';
    fav = {};
    roomSel = {};
    cur = (stayByName(featuredName) ?? stays.first).id;

    loc = '전체';
    kind = '전체';
    shown = 20;
    ppl = 3;
    lv = '고등학생';
    esc = '아니오';
    doc = '준비 가능';
    bud = '';
    fac = ['수영장'];
    filter = [...V.values];
    filterOpen = false;

    final f = stayById(cur);
    inquiries = [
      Inquiry(
        id: 2,
        mine: false,
        stay: f.id,
        n: f.n,
        room: f.rooms.last.n,
        text:
            '안녕하세요, ${f.n} 담당자님. 11월 25일 고등학생 4명이 보호자 없이 1박 숙박이 가능한지 문의드립니다. 취소·환불 규정도 알려 주세요.',
        ai: true,
        edited: false,
        answered: false,
        reply: '',
        d: '11.18',
      ),
      Inquiry(
        id: 1,
        mine: false,
        stay: f.id,
        n: f.n,
        room: f.rooms.first.n,
        text: '안녕하세요. 고등학생 3명 보호자 없이 숙박 가능한가요?',
        ai: false,
        edited: false,
        answered: true,
        reply: '보호자 동의서와 신분증 사본을 제출하시면 가능해요.',
        d: '11.17',
      ),
    ];
    qs = [true, true, false, false];
    qOther = '';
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
      OpAccount('김사장', 'gyeongpo@mail.com', '경포비치호텔', '1234'),
      OpAccount('이사장', 'yaja@mail.com', '호텔야자 강릉역점', '1234'),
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
  Room get room => stay.rooms[roomIdx.clamp(0, stay.rooms.length - 1)];

  /// 선택한 객실 기준 1박 요금.
  String get price => room.p;

  bool get canBook => (stay.v == V.ok || stay.v == V.co) && ppl <= room.m;

  /// 검색 조건(판정·지역·유형·1인 예산)에 맞는 숙소.
  List<Stay> get filtered {
    final budget = int.tryParse(bud.replaceAll(RegExp(r'\D'), ''));
    return stays
        .where(
          (s) =>
              filter.contains(s.v) &&
              (loc == '전체' || s.dong == loc) &&
              (kind == '전체' || s.type == kind) &&
              (budget == null || s.price / ppl <= budget),
        )
        .toList();
  }

  /// 숙소가 많은 읍·면·동 (검색 지역 칩)
  List<String> get dongs {
    final c = <String, int>{};
    for (final s in stays) {
      c[s.dong] = (c[s.dong] ?? 0) + 1;
    }
    final l = c.keys.where((d) => d.isNotEmpty).toList()
      ..sort((a, b) => c[b]!.compareTo(c[a]!));
    return ['전체', ...l.take(7)];
  }

  // ── 공공데이터 API ──

  /// 관광공사 숙박 정보로 사진·유형을 채운다. 키가 없으면 CSV만 쓴다.
  Future<void> loadTour() async {
    if (!api.enabled) {
      apiStatus = 'off';
      notifyListeners();
      return;
    }
    if (apiStatus == 'loading' || apiStatus == 'ok') return;
    apiStatus = 'loading';
    notifyListeners();
    try {
      final list = await api.searchStay();
      final (dup, added) = mergeTourStays(StayDb.all, list);
      apiMatched = dup;
      StayDb.sort();
      apiStatus = 'ok';
      apiMsg = '강릉 숙박 ${list.length}곳 · CSV와 겹침 $dup곳(CSV 기준) · 새로 추가 $added곳';
    } catch (e) {
      apiStatus = 'error';
      apiMsg = '$e';
    }
    notifyListeners();
  }

  /// 상세 화면 사진 (detailImage2). 실패하면 대표 사진만 쓴다.
  Future<void> loadPhotos(Stay st) async {
    if (st.photos != null || st.contentId == null || !api.enabled) return;
    st.photos = [?st.image];
    try {
      final l = await api.images(st.contentId!);
      st.photos = [?st.image, ...l.where((u) => u != st.image)];
    } catch (_) {}
    notifyListeners();
  }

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
