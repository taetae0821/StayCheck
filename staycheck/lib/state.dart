import 'dart:async';

import 'package:flutter/widgets.dart';

import 'data.dart';
import 'services/ai.dart';
import 'services/backend.dart';
import 'services/tour_api.dart';

class Inquiry {
  int id;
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

/// 학생 ↔ 보호자 채팅 한 줄. link면 동의서 링크 카드로 그린다.
class ChatMsg {
  final bool fromStudent;
  final String text;
  final bool link;
  final DateTime at;
  ChatMsg(this.fromStudent, this.text, {this.link = false, DateTime? at})
    : at = at ?? DateTime.now();
}

/// 결제까지 끝난 예약
class Reservation {
  int id;
  final String stayId, stayName, room;
  final DateTime checkIn;
  final int nights, price;
  final List<String> guests; // 투숙객 이름 (첫 번째가 예약한 학생)
  final String? owner; // 예약한 회원 (DB 모드: 사용자 id, 시연 모드: 이메일)
  Reservation({
    required this.id,
    required this.stayId,
    required this.stayName,
    required this.room,
    required this.checkIn,
    required this.nights,
    required this.price,
    required this.guests,
    this.owner,
  });

  int get people => guests.length;
  DateTime get checkOut => checkIn.add(Duration(days: nights));
  String get dates => stayDates(checkIn, nights);

  /// 체크아웃 날이 지났는지
  bool isPast(DateTime today) => !checkOut.isAfter(dateOnly(today));
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String _md(DateTime d) =>
    '${d.month.toString().padLeft(2, '0')}.${d.day.toString().padLeft(2, '0')}';

/// 12.20 ~ 12.21 (1박)
String stayDates(DateTime checkIn, int nights) =>
    '${_md(checkIn)} ~ ${_md(checkIn.add(Duration(days: nights)))} ($nights박)';

/// 날짜와 요일: 12.20 (토)
String dayLabel(DateTime d) =>
    '${_md(d)} (${const ['월', '화', '수', '목', '금', '토', '일'][d.weekday - 1]})';

/// 운영자의 숙소 등록 요청. 관리자가 승인해야 앱에 공개되고 예약을 받는다.
class StayRequest {
  String id;
  final String name, type, address, tel;
  final int rooms;
  final String? owner; // 요청한 운영자 (DB 모드: 사용자 id, 시연 모드: 이메일)
  final String? claim; // 공공데이터에 이미 있는 숙소면 그 이름 (연결 요청)
  String status; // pending · approved · rejected
  String reason; // 반려 사유
  final DateTime created;
  StayRequest({
    required this.id,
    required this.name,
    required this.type,
    required this.address,
    required this.tel,
    required this.rooms,
    required this.owner,
    this.claim,
    this.status = 'pending',
    this.reason = '',
    DateTime? created,
  }) : created = created ?? DateTime.now();

  /// 앱에서 쓰는 숙소 이름 (연결 요청이면 공공데이터 숙소 이름)
  String get stayName => claim ?? name;
  bool get pending => status == 'pending';
  bool get approved => status == 'approved';

  String get statusLabel => switch (status) {
    'approved' => '승인됨',
    'rejected' => '반려됨',
    _ => '승인 대기',
  };
}

class OpAccount {
  String name, email, stay, pw;
  final String? id; // Supabase 사용자 id (DB 모드)
  OpAccount(this.name, this.email, this.stay, this.pw, {this.id});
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
  AppState({TourApi? api, this.backend}) : api = api ?? TourApi() {
    _init();
  }

  /// Supabase 연결. null이면 메모리에만 저장하는 시연 모드.
  final Backend? backend;
  bool get online => backend != null;

  /// 마지막 DB 동기화 오류 (화면 하단 알림용)
  String syncError = '';

  // ── 탐색 ──
  late bool searched;

  /// 검색어 (숙소 이름·동·유형·주소)
  late String query;

  /// 조건 검색에서 인원을 정했는지. 정하지 않았으면 인원 초과 판단을 하지 않는다.
  late bool pplSet;
  late String cat;
  late Map<String, bool> fav;
  late Map<String, int> roomSel;
  late String cur;

  // ── 검색 조건 ──
  late String lv, esc, doc;

  /// 검색 필터: 지역(읍·면·동)·숙소 유형은 여러 개 고를 수 있다 (비어 있으면 전체).
  late Set<String> locs, kinds;

  /// 1인 1박 예산 구간 (원). budHi가 [budMax]면 상한 없음.
  late int budLo, budHi;
  static const budMax = 100000, budStep = 5000;
  late int shown; // 검색 결과에 보여 줄 개수
  late int ppl;
  late List<String> fac;
  late List<V> filter;

  // ── 문의 ──
  late List<Inquiry> inquiries;
  late List<bool> qs;
  late String qOther; // 직접 적은 궁금한 점 (AI가 문의 글로 정리)

  /// AI가 정리한 문의 글 (질문을 바꾸면 지운다), 만드는 중인지, 안내 문구
  String? aiDraft;
  bool aiBusy = false;
  String aiMsg = '';
  late bool gen, edited;
  late String msg, baseMsg;

  // ── 동의서 · 승인 · 결제 ──
  late bool linkMade;
  late String stName, stBirth, stLevel, gName, gRel, gPhone;

  // ── 채팅 (학생 ↔ 보호자, 동의서 링크 보내기) ──
  late List<ChatMsg> chat;

  /// true면 채팅을 보호자 쪽에서 본다 (시연 영상용)
  late bool chatAsGuardian;

  /// 동의서 링크를 채팅으로 보냈는지
  bool get linkSent => chat.any((m) => m.link);

  void sendChat(String text, {bool link = false}) =>
      update(() => chat.add(ChatMsg(!chatAsGuardian, text, link: link)));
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

  // ── 예약 일정 · 투숙객 (동의서 요청할 때 정한다) ──
  late DateTime checkIn;
  late int nights;
  late List<String> guests; // 투숙객 이름, 인원 수만큼

  /// 결제까지 끝난 예약 (회원은 내 예약, 운영자는 내 숙소 예약만 본다)
  late List<Reservation> reservations;

  /// 12.20 ~ 12.21 (1박)
  String get dateText => stayDates(checkIn, nights);
  late String pay, pin, pinMsg;
  late List<bool> payChecks;

  // ── 사용자 계정 ──
  late List<(String name, String email, String pw)> users;
  String? userEmail;

  // ── 운영자 · 관리자 ──
  late String? staff; // 로그인한 운영자 이메일 또는 'admin'

  /// 운영자가 지금 보고 있는 숙소 이름 (내 숙소 목록에서 고른 곳)
  String? opCur;

  /// 운영자의 숙소 등록 요청 (관리자 승인 대기 · 승인 · 반려)
  late List<StayRequest> stayRequests;

  /// 관리자 알림: 승인을 기다리는 숙소 등록 요청 수
  int get pendingStayRequests => stayRequests.where((r) => r.pending).length;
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
    query = '';
    pplSet = false;
    cat = '전체';
    fav = {};
    roomSel = {};
    cur = (stayByName(featuredName) ?? stays.first).id;

    locs = {};
    kinds = {};
    shown = 20;
    ppl = 3;
    lv = '고등학생';
    esc = '아니오';
    doc = '준비 가능';
    budLo = 0;
    budHi = budMax;
    fac = ['수영장'];
    filter = [...V.values];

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
    aiDraft = null;
    aiBusy = false;
    aiMsg = '';
    gen = false;
    edited = false;
    msg = '';
    baseMsg = '';

    linkMade = false;
    // 시연: 보호자와 나눈 앞 대화
    final t0 = DateTime.now().subtract(const Duration(minutes: 12));
    chat = [
      ChatMsg(false, '강릉 여행 숙소는 정했어?', at: t0),
      ChatMsg(
        true,
        '응! 친구들이랑 묵을 곳 찾았어. 보호자 동의가 필요해서 링크 보낼게',
        at: t0.add(const Duration(minutes: 1)),
      ),
      ChatMsg(false, '그래 보내 봐', at: t0.add(const Duration(minutes: 2))),
    ];
    chatAsGuardian = false;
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
    checkIn = dateOnly(DateTime.now()).add(const Duration(days: 14));
    nights = 1;
    guests = [];
    reservations = _demoReservations();
    pay = '간편결제';
    pin = '';
    pinMsg = '';
    payChecks = [false, false, false];

    users = [('이학생', 'student@stay.check', '1234')];
    userEmail = null;

    staff = null;
    opCur = null;
    StayDb.all.removeWhere((s) => s.source == 'operator');
    // 시연 모드: 관리자 알림을 보여 줄 등록 요청 한 건
    stayRequests = backend != null
        ? []
        : [
            StayRequest(
              id: 'demo-1',
              name: '솔바람펜션',
              type: '펜션',
              address: '강원특별자치도 강릉시 사천면 해안로 123',
              tel: '033-640-1234',
              rooms: 6,
              owner: 'yaja@mail.com',
              created: DateTime.now().subtract(const Duration(hours: 3)),
            ),
          ];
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
      for (final (n, e, st) in demoOperators) OpAccount(n, e, st, '1234'),
    ];
    operated = {};
  }

  /// 시연 모드에서 운영자 화면에 보일 예약 (DB 모드는 DB에서 읽는다)
  List<Reservation> _demoReservations() {
    if (backend != null) return [];
    final f = stayByName(featuredName);
    if (f == null) return [];
    final t = dateOnly(DateTime.now());
    return [
      Reservation(
        id: 2,
        stayId: f.id,
        stayName: f.n,
        room: f.rooms.first.n,
        checkIn: t.add(const Duration(days: 5)),
        nights: 1,
        price: f.rooms.first.price,
        guests: ['박민준', '최서연'],
        owner: 'demo-2',
      ),
      Reservation(
        id: 1,
        stayId: f.id,
        stayName: f.n,
        room: f.rooms.first.n,
        checkIn: t.add(const Duration(days: 12)),
        nights: 2,
        price: f.rooms.first.price * 2,
        guests: ['김하늘', '정우진'],
        owner: 'demo-1',
      ),
    ];
  }

  /// 인원 수에 맞춰 투숙객 이름 칸을 늘리거나 줄인다. 첫 칸은 내 이름으로 채운다.
  void fitGuests() {
    final me = users.where((u) => u.$2 == userEmail).firstOrNull?.$1 ?? '';
    if (guests.isEmpty) guests = [me];
    if (guests.first.isEmpty && me.isNotEmpty) guests[0] = me;
    while (guests.length < ppl) {
      guests.add('');
    }
    if (guests.length > ppl) guests = guests.sublist(0, ppl);
  }

  /// 결제가 끝나면 예약을 만든다.
  Reservation book() {
    fitGuests();
    final r = Reservation(
      id: DateTime.now().millisecondsSinceEpoch,
      stayId: stay.id,
      stayName: stay.n,
      room: room.n,
      checkIn: checkIn,
      nights: nights,
      price: room.price * (roomsNeeded ?? 1) * nights,
      guests: [for (final g in guests) g.trim()],
      owner: meKey,
    );
    reservations.insert(0, r);
    bg((b) async => r.id = await b.addReservation(r));
    return r;
  }

  /// 내가 한 예약 (체크인 날짜 순)
  List<Reservation> get myReservations =>
      reservations.where((r) => r.owner == meKey).toList()
        ..sort((a, b) => a.checkIn.compareTo(b.checkIn));

  /// 숙소 한 곳의 예약 (체크인 날짜 순)
  List<Reservation> reservationsFor(String stayName) =>
      reservations.where((r) => r.stayName == stayName).toList()
        ..sort((a, b) => a.checkIn.compareTo(b.checkIn));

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
  /// 조건 검색에서 정한 인원 (검색 전이면 null: 몇 명인지 모른다)
  int? get party => pplSet ? ppl : null;

  /// 지금 인원에 필요한 객실 수 (묵을 수 없으면 null).
  /// 인원을 모르면 1로 보고 인원 초과를 따지지 않는다.
  int? get roomsNeeded =>
      party == null ? 1 : room.roomsFor(party!, stay.policy);

  /// 1박 요금: 객실 요금 × 필요한 객실 수
  String get price => won(room.price * (roomsNeeded ?? 1));

  /// 앱으로 예약 요청을 보낼 수 있는지: 모든 숙소를 앱으로 예약한다 (트립닷컴처럼).
  /// 청소년 투숙 불가 숙소와 인원이 맞는 객실이 없을 때만 막는다.
  /// 정책을 아직 모르는 숙소도 요청할 수 있고, 승인 단계에서 숙소 정책을 확인한다.
  bool get canBook => stay.v != V.no && roomsNeeded != null;

  /// DB 모드: 운영자가 연결된 숙소 이름 (DB의 operated_stays 함수가 알려 준다)
  late Set<String> operated;

  /// 운영자가 연결된 숙소: 관리자가 맡긴 숙소 + 운영자가 앱에서 등록한 숙소.
  /// 운영자가 없으면 동의서를 승인할 사람이 없어 앱으로 예약할 수 없다.
  Set<String> get operatedStays => {
    if (online)
      ...operated
    else ...[
      for (final a in accounts)
        if (a.stay.isNotEmpty) a.stay,
      for (final r in stayRequests)
        if (r.approved) r.stayName,
    ],
  };

  /// 운영자 계정이 연결된 숙소인지. 연결이 없으면 예약 승인은 앱 운영팀이 대신 한다
  /// (시연: 운영자 계정 아무거나로 처리).
  bool hasOperator(Stay s) => operatedStays.contains(s.n);

  /// 학생 앱에 보이는 숙소: 영업 중인 모든 숙소 (공공데이터 + 운영자가 등록해 승인된 숙소).
  List<Stay> get listed => stays;

  /// 검색 조건(판정·지역·유형·1인 예산)에 맞는 숙소.
  List<Stay> get filtered => listed.where((s) {
    final per = s.price / ppl; // 1인 1박
    return matchesQuery(s) &&
        filter.contains(s.v) &&
        (locs.isEmpty || locs.contains(s.dong)) &&
        (kinds.isEmpty || kinds.contains(s.type)) &&
        per >= budLo &&
        (budHi >= budMax || per <= budHi);
  }).toList();

  /// 검색어가 숙소 이름·동·유형·주소 중 하나에 들어 있는지 (띄어쓰기 무시)
  bool matchesQuery(Stay s) {
    final q = query.replaceAll(' ', '').toLowerCase();
    if (q.isEmpty) return true;
    return [
      s.n,
      s.dong,
      s.type,
      s.road,
      s.jibun,
    ].any((t) => t.replaceAll(' ', '').toLowerCase().contains(q));
  }

  // ── 인기 숙소 ──
  // 순위 점수 = 예약 수 + 찜 수.
  // 시연: 다른 학생들의 예약·찜은 숙소마다 고정된 가데이터로 깔고,
  // 앱에서 실제로 한 예약과 내 찜을 그 위에 더한다.

  static int _seed(String id) {
    var h = 0x811c9dc5; // FNV-1a: 실행할 때마다 같은 값
    for (final c in id.codeUnits) {
      h = ((h ^ c) * 0x01000193) & 0xffffffff;
    }
    return h;
  }

  /// 예약 수 (가데이터 + 앱에서 한 예약)
  int bookCount(Stay s) {
    final base = _seed(s.id) % 30 + (hasOperator(s) ? 25 : 0);
    return base + reservations.where((r) => r.stayId == s.id).length;
  }

  /// 찜 수 (가데이터 + 내 찜)
  int favCount(Stay s) {
    final base = (_seed(s.id) >> 8) % 60 + (hasOperator(s) ? 35 : 0);
    return base + (fav[s.id] == true ? 1 : 0);
  }

  int popScore(Stay s) => bookCount(s) + favCount(s);

  /// 인기 숙소 TOP 10: 예약할 수 없는(청소년 불가) 숙소는 뺀다
  List<Stay> get top10 {
    final l = listed.where((s) => s.v != V.no).toList()
      ..sort((a, b) => popScore(b).compareTo(popScore(a)));
    return l.take(10).toList();
  }

  /// 고른 질문 + 직접 적은 내용을 AI로 문의 글 하나로 정리한다.
  /// AI를 못 쓰면 기본 문구를 그대로 두고 이유를 알려 준다.
  Future<void> makeAiDraft() async {
    if (aiBusy) return;
    update(() {
      aiBusy = true;
      aiMsg = '';
    });
    final t = await Ai.inquiry({
      'stay': stay.n,
      'room': room.n,
      'date': '${checkIn.month}월 ${checkIn.day}일',
      'nights': nights,
      'level': lv,
      'people': ppl,
      'escort': esc,
      'questions': [
        for (var i = 0; i < inquiryQuestions.length; i++)
          if (qs[i]) inquiryQuestions[i],
      ],
      'note': qOther,
    });
    update(() {
      aiBusy = false;
      if (t != null) {
        aiDraft = t;
        msg = '';
        edited = false;
      } else {
        aiMsg = Ai.enabled
            ? 'AI 연결에 실패해서 기본 문구를 보여 드려요'
            : 'AI 키가 등록되지 않아 기본 문구를 보여 드려요';
      }
    });
  }

  /// 예산 구간을 정했는지 (기본값 0원 ~ 상한 없음이 아니면)
  bool get budSet => budLo > 0 || budHi < budMax;

  /// 켜져 있는 필터 개수 (필터 버튼 배지)
  int get filterCount =>
      locs.length +
      kinds.length +
      (budSet ? 1 : 0) +
      (filter.length < V.values.length ? 1 : 0);

  /// 필터를 처음 상태로 (지역·유형·예산·판정)
  void resetFilters() => update(() {
    locs = {};
    kinds = {};
    budLo = 0;
    budHi = budMax;
    filter = [...V.values];
  });

  /// 숙소가 많은 읍·면·동 (검색 지역 칩)
  List<String> get dongs {
    final c = <String, int>{};
    for (final s in listed) {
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
      StayDb.assignAiPhotos(); // 새로 추가된 숙소에도 사진을 나눠 준다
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

  // ── Supabase 동기화 ──

  /// 저장 요청을 보내고, 실패하면 [syncError]에 남긴다.
  Future<void> bg(Future<void> Function(Backend b) f) async {
    final b = backend;
    if (b == null) return;
    try {
      await f(b);
    } catch (e) {
      syncError = backendError(e);
      notifyListeners();
    }
  }

  /// 저장된 로그인 세션이 있으면 프로필·데이터를 불러오고 갈 화면을 돌려준다.
  Future<String?> restoreSession() async {
    final b = backend;
    if (b == null) return null;
    await bg((b) => loadPolicies());
    await bg((b) => loadRegistered());
    await bg((b) => loadOperated());
    if (!b.signedIn) return null;
    try {
      return await afterLogin();
    } catch (_) {
      return null;
    }
  }

  /// 로그인 직후: 프로필로 역할을 정하고 데이터를 불러온다. 갈 화면을 돌려준다.
  Future<String> afterLogin() async {
    final b = backend!;
    final p = await b.myProfile();
    if (p == null) {
      throw Exception('프로필이 없어요. supabase/schema.sql 을 실행했는지 확인해 주세요.');
    }
    final email = '${p['email']}', name = '${p['name']}';
    final role = '${p['role']}';
    userEmail = null;
    staff = null;
    if (role == 'admin') {
      staff = 'admin';
    } else if (role == 'operator') {
      staff = email;
      accounts = [
        OpAccount(name, email, '${p['stay_name'] ?? ''}', '', id: b.uid),
      ];
    } else {
      users = [(name, email, '')];
      userEmail = email;
    }
    await syncData();
    return switch (role) {
      'admin' => 'ad-home',
      'operator' => 'op-home',
      _ => 'home',
    };
  }

  /// 정책 · 찜 · 문의 · (관리자) 운영자 목록을 DB에서 다시 읽는다.
  Future<void> syncData() async {
    final b = backend;
    if (b == null) return;
    await loadPolicies();
    await loadRegistered();
    await loadOperated();
    if (userEmail != null) {
      fav = {for (final id in await b.favorites()) id: true};
    }
    final me = b.uid;
    inquiries = [
      for (final r in await b.inquiries())
        Inquiry(
          id: (r['id'] as num).toInt(),
          mine: r['user_id'] == me,
          stay: '${r['stay_id']}',
          n: '${r['stay_name']}',
          room: '${r['room']}',
          text: '${r['body']}',
          ai: r['ai'] == true,
          edited: r['edited'] == true,
          answered: r['answered'] == true,
          reply: '${r['reply'] ?? ''}',
          d: _md('${r['created_at']}'),
        ),
    ];
    reservations = [
      for (final r in await b.reservations())
        Reservation(
          id: (r['id'] as num).toInt(),
          stayId: '${r['stay_id']}',
          stayName: '${r['stay_name']}',
          room: '${r['room'] ?? ''}',
          checkIn: DateTime.parse('${r['check_in']}'),
          nights: (r['nights'] as num?)?.toInt() ?? 1,
          price: (r['price'] as num?)?.toInt() ?? 0,
          guests: [for (final g in (r['guests'] as List? ?? [])) '$g'],
          owner: r['user_id'] as String?,
        ),
    ];
    if (staff == 'admin') await loadOperators();
    syncError = '';
    notifyListeners();
  }

  Future<void> loadPolicies() async {
    final rows = await backend!.policies();
    policies
      ..clear()
      ..addAll({
        for (final e in rows.entries) e.key: StayPolicy.fromJson(e.value),
      });
    StayDb.sort();
    notifyListeners();
  }

  Future<void> loadOperated() async {
    operated = (await backend!.operatedStays()).toSet();
    notifyListeners();
  }

  /// 숙소 등록 요청을 DB에서 읽는다 (관리자: 전부, 운영자: 내 요청 + 승인된 숙소).
  Future<void> loadRegistered() async {
    stayRequests = [
      for (final r in await backend!.registeredStays())
        StayRequest(
          id: '${r['id']}',
          name: '${r['name']}',
          type: '${r['kind']}',
          address: '${r['address'] ?? ''}',
          tel: '${r['tel'] ?? ''}',
          rooms: (r['rooms'] as num?)?.toInt() ?? 0,
          owner: r['created_by'] as String?,
          claim: r['claim'] as String?,
          status: '${r['status'] ?? 'pending'}',
          reason: '${r['reject_reason'] ?? ''}',
          created: DateTime.tryParse('${r['created_at']}'),
        ),
    ];
    applyApproved();
    notifyListeners();
  }

  /// 승인된 새 숙소를 숙소 목록에 넣는다 (승인 대기·반려는 학생 앱에 안 보인다).
  void applyApproved() {
    StayDb.all.removeWhere((s) => s.source == 'operator');
    StayDb.putRegistered([
      for (final r in stayRequests)
        if (r.approved && r.claim == null)
          registeredStay(
            id: r.id,
            name: r.name,
            type: r.type,
            address: r.address,
            tel: r.tel,
            rooms: r.rooms,
            owner: r.owner,
          ),
    ]);
  }

  /// 내가 등록한 숙소를 구분하는 값 (DB 모드: 사용자 id, 시연 모드: 이메일)
  String? get meKey => online ? backend!.uid : (staff ?? userEmail);

  /// 운영자 한 명의 숙소: 맡긴 숙소 + 승인된 등록 요청
  List<String> stayNamesOf(OpAccount a) => {
    if (a.stay.isNotEmpty) a.stay,
    for (final r in stayRequests)
      if (r.approved && (r.owner == a.email || r.owner == a.id)) r.stayName,
  }.toList();

  /// 등록 요청한 운영자 (이름 · 이메일)
  String requesterOf(StayRequest r) {
    final a = accounts
        .where((a) => a.email == r.owner || (a.id != null && a.id == r.owner))
        .firstOrNull;
    return a == null ? '운영자' : '${a.name} (${a.email})';
  }

  /// 내 숙소 등록 요청 (최근 것 먼저)
  List<StayRequest> get myStayRequests =>
      stayRequests.where((r) => r.owner == meKey).toList()
        ..sort((a, b) => b.created.compareTo(a.created));

  /// 운영자 숙소 등록 요청. 관리자가 승인해야 공개된다. 실패하면 오류 문구.
  /// 공공데이터에 이미 있는 숙소 이름이면 새로 만들지 않고 그 숙소에 연결을 요청한다.
  Future<String?> registerStay({
    required String name,
    required String type,
    required String address,
    required String tel,
    required int rooms,
  }) async {
    final n = name.trim();
    if (n.isEmpty) return '숙소 이름을 입력해 주세요';
    if (address.trim().isEmpty) return '주소를 입력해 주세요';
    final existing = stays
        .where((s) => s.source != 'operator' && normName(s.n) == normName(n))
        .firstOrNull;
    final key = existing?.n ?? n;
    if (operatedStays.contains(key)) return '이미 운영자가 있는 숙소예요';
    if (stayRequests.any((r) => r.pending && r.stayName == key)) {
      return '이미 승인을 기다리는 등록 요청이 있어요';
    }
    final req = StayRequest(
      id: '${DateTime.now().millisecondsSinceEpoch}',
      name: n,
      type: type,
      address: address.trim(),
      tel: tel.trim(),
      rooms: rooms,
      owner: meKey,
      claim: existing?.n,
    );
    if (online) {
      try {
        final r = await backend!.addStay(
          name: n,
          type: type,
          address: address,
          tel: tel,
          rooms: rooms,
          claim: existing?.n,
        );
        req.id = '${r['id']}';
      } catch (e) {
        return backendError(e);
      }
    }
    stayRequests.insert(0, req);
    notifyListeners();
    return null;
  }

  /// 관리자: 등록 요청 승인·반려. 실패하면 오류 문구.
  Future<String?> reviewStayRequest(
    StayRequest r, {
    required bool approve,
    String reason = '',
  }) async {
    if (!approve && reason.trim().isEmpty) return '반려 사유를 적어 주세요';
    if (approve && operatedStays.contains(r.stayName)) {
      return '이미 운영자가 있는 숙소예요';
    }
    if (online) {
      try {
        await backend!.reviewStay(r.id, approve: approve, reason: reason);
      } catch (e) {
        return backendError(e);
      }
    }
    r.status = approve ? 'approved' : 'rejected';
    r.reason = approve ? '' : reason.trim();
    applyApproved();
    if (online && approve) await bg((b) => loadOperated());
    notifyListeners();
    return null;
  }

  Future<void> loadOperators() async {
    accounts = [
      for (final r in await backend!.operators())
        OpAccount(
          '${r['name']}',
          '${r['email']}',
          '${r['stay_name'] ?? ''}',
          '',
          id: '${r['id']}',
        ),
    ];
    notifyListeners();
  }

  Future<void> signOut() async {
    userEmail = null;
    staff = null;
    fav = {};
    notifyListeners();
    await bg((b) => b.signOut());
  }

  void toggleFav(String id) {
    final on = !(fav[id] == true);
    update(() => fav[id] = on);
    if (userEmail != null) bg((b) => b.setFavorite(id, on));
  }

  static String _md(String iso) {
    final t = DateTime.tryParse(iso)?.toLocal();
    if (t == null) return '';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(t.month)}.${two(t.day)}';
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
