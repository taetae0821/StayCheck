import 'package:flutter/services.dart';

import 'theme.dart';
import 'services/survey.dart';

/// 숙소 입실 판정.
enum V { ok, co, pe, no }

extension VX on V {
  String get label => const {
    V.ok: '확인 완료',
    V.co: '조건부 가능',
    V.pe: '추가 확인 필요',
    V.no: '이용 불가',
  }[this]!;

  Color color(Pal p) => switch (this) {
    V.ok => p.ok,
    V.co => p.co,
    V.pe => p.pe,
    V.no => p.no,
  };

  /// 판정 단계(0=이용 불가 … 3=확인 완료).
  int get level => const {V.no: 0, V.pe: 1, V.co: 2, V.ok: 3}[this]!;
}

// ───────────────────────── CSV ─────────────────────────

/// 따옴표("…")로 감싼 필드와 그 안의 쉼표·줄바꿈을 처리하는 CSV 파서.
List<List<String>> parseCsv(String text) {
  if (text.startsWith('﻿')) text = text.substring(1);
  final rows = <List<String>>[];
  var row = <String>[];
  final f = StringBuffer();
  var q = false;
  for (var i = 0; i < text.length; i++) {
    final c = text[i];
    if (q) {
      if (c == '"') {
        if (i + 1 < text.length && text[i + 1] == '"') {
          f.write('"');
          i++;
        } else {
          q = false;
        }
      } else {
        f.write(c);
      }
    } else if (c == '"') {
      q = true;
    } else if (c == ',') {
      row.add(f.toString());
      f.clear();
    } else if (c == '\n' || c == '\r') {
      if (c == '\r' && i + 1 < text.length && text[i + 1] == '\n') i++;
      row.add(f.toString());
      f.clear();
      if (row.length > 1 || row.first.isNotEmpty) rows.add(row);
      row = <String>[];
    } else {
      f.write(c);
    }
  }
  if (f.isNotEmpty || row.isNotEmpty) {
    row.add(f.toString());
    rows.add(row);
  }
  return rows;
}

// ───────────────────────── 모델 ─────────────────────────

class Room {
  final String n, t, z, bd, am;
  final int b, m, price;
  final List<Color> pal;
  const Room({
    required this.n,
    required this.t,
    required this.z,
    required this.bd,
    required this.b,
    required this.m,
    required this.price,
    required this.am,
    required this.pal,
  });

  String get p => won(price);

  /// [ppl]명이 이 객실에 묵으려면 필요한 객실 수. 묵을 수 없으면 null.
  /// 한 객실 최대 인원을 넘으면, 숙소가 객실 분리 단체 투숙을 받을 때만 여러 객실로 나눈다.
  int? roomsFor(int ppl, StayPolicy? pol) {
    if (ppl <= m) return 1;
    if (pol?.splitRooms == true) return (ppl + m - 1) ~/ m;
    return null;
  }
}

/// 숙소 운영자가 앱에서 저장한 청소년 숙박 정책.
class StayPolicy {
  final V v;
  final String reason, facilities, summary, checked;
  final int? price; // 운영자가 요금을 넣지 않으면 공공데이터 업태로 추정
  final int fresh, docs, cancel;
  final List<String> requiredDocs;
  final int? maxPeople; // 한 객실 최대 인원 (조사 데이터)
  final bool? splitRooms; // 객실을 나누면 단체 투숙 가능 (null: 모름)
  final String source; // 'operator'(운영자 저장) 또는 'survey'(숙소데이터 조사)
  const StayPolicy({
    required this.v,
    required this.reason,
    required this.summary,
    required this.fresh,
    required this.docs,
    required this.cancel,
    required this.checked,
    this.facilities = '',
    this.price,
    this.requiredDocs = const [],
    this.maxPeople,
    this.splitRooms,
    this.source = 'operator',
  });

  /// DB(stay_policies.data) 저장용
  Map<String, dynamic> toJson() => {
    'v': v.name,
    'reason': reason,
    'facilities': facilities,
    'summary': summary,
    'checked': checked,
    'price': price,
    'fresh': fresh,
    'docs': docs,
    'cancel': cancel,
    'requiredDocs': requiredDocs,
    'maxPeople': maxPeople,
    'splitRooms': splitRooms,
  };

  factory StayPolicy.fromJson(Map<String, dynamic> j) => StayPolicy(
    v: V.values.firstWhere((x) => x.name == j['v'], orElse: () => V.pe),
    reason: '${j['reason'] ?? ''}',
    facilities: '${j['facilities'] ?? ''}',
    summary: '${j['summary'] ?? ''}',
    checked: '${j['checked'] ?? ''}',
    price: (j['price'] as num?)?.toInt(),
    fresh: (j['fresh'] as num?)?.toInt() ?? 0,
    docs: (j['docs'] as num?)?.toInt() ?? 0,
    cancel: (j['cancel'] as num?)?.toInt() ?? 0,
    requiredDocs: [for (final d in (j['requiredDocs'] as List? ?? [])) '$d'],
    maxPeople: (j['maxPeople'] as num?)?.toInt(),
    splitRooms: j['splitRooms'] as bool?,
  );
}

/// 운영자가 저장한 정책 (키: 공공데이터 사업장명).
/// 공공데이터로 들어온 숙소는 처음엔 정책이 없어 모두 '추가 확인 필요'다.
final Map<String, StayPolicy> policies = {};

/// 숙소데이터.csv 조사로 확인한 정책 (키: 사업장명). 운영자 정책이 있으면 그쪽이 우선.
final Map<String, StayPolicy> surveyPolicies = {};

/// 시연용 AI 이미지 묶음: assets/photos/types/ 의 파일 이름이 이 말로 시작하면
/// 그 유형의 묶음에 들어간다. 한 사진이 여러 묶음에 들어가도 된다.
/// 파일 이름 앞의 번호(01_, 02_ …)는 빼고 본다. 한 사진이 여러 묶음에 들어가도 된다.
const aiPoolPrefixes = <String, List<String>>{
  '호텔': [
    'hotel', 'city_hotel', 'apartment_hotel', 'beach_hotel', 'night_hotel',
    '호텔', //
  ],
  '모텔·여관': [
    'motel', 'city_hotel', 'night_hotel', 'room_double', 'double_room',
    'twin_room', 'hotel_room_double', 'other_room', '모텔', //
  ],
  '기타': [
    'apartment_hotel', 'motel_building', 'other_room', 'room_double',
    'double_room', 'ocean_view_room', 'ocean_suite', 'ocean_lounge',
    'guest_suite', 'wooden_suite', 'hanok', 'wood_cabin', 'glamping', '기타', //
  ],
  '펜션': [
    'pension', 'garden_pension', 'wood_cabin', 'wooden_suite', 'hanok',
    'glamping', '펜션', //
  ],
  '게스트하우스': ['guesthouse', 'hanok', 'guest_suite', '게스트하우스'],
  '풀빌라': ['pool_villa', 'indoor_pool', '풀빌라'],
  '리조트': ['resort', 'coastal_resort', 'ocean_lounge', '리조트'],
  '객실': [
    'guest_room', 'room_', 'hotel_room', 'hotel_twin_room', 'hotel_suite',
    'double_room', 'twin_room', 'guest_suite', 'ocean_suite', 'ocean_lounge',
    'other_room', 'ocean_view_room', 'wooden_suite', '객실', //
  ],
};

/// 유형 → AI 이미지 경로 목록 (사진을 읽은 뒤 [StayDb.loadLocalPhotos]가 채운다)
final Map<String, List<String>> aiPools = {};

/// assets/photos/rooms/ 의 객실(방) 사진
final List<String> roomPhotos = [];

/// assets/photos/bathrooms/ 의 욕실(화장실) 사진: 숙소마다 1장
final List<String> bathPhotos = [];

/// 숙소 유형에 맞는 객실 사진: 이름이 유형 말로 시작하는 사진, 없으면 전부.
List<String> roomPhotosFor(String type) {
  const extra = {
    '펜션': ['hanok'],
    '게스트하우스': ['dorm'],
  };
  final keys = [...?aiPoolPrefixes[type], ...?extra[type]];
  final mine = roomPhotos.where((f) {
    final stem = Uri.decodeComponent(
      f.split('/').last,
    ).toLowerCase().replaceFirst(RegExp(r'^\d+_'), '');
    return keys.any(stem.startsWith);
  }).toList();
  return mine.isNotEmpty ? mine : roomPhotos;
}

/// 객실 썸네일: 그 숙소에 나눠 준 객실 사진에서 객실 순서대로 고른다.
String? roomAiPhoto(Stay s, int room) {
  final rooms = s.aiRooms;
  if (rooms.isNotEmpty) return rooms[room % rooms.length];
  final l = aiPools['객실'];
  if (l == null || l.isEmpty) return null;
  return l[(s.aiRank * 3 + room) % l.length];
}

/// assets/photos/ 에 넣은 실제 사진 (키: 숙소ID·사업장명 → 경로 목록)
final Map<String, List<String>> localPhotos = {};

/// 숙소 한 곳: CSV(행정안전부 숙박업 인허가) 또는 관광공사 API에서 온 강릉 숙소.
class Stay {
  final String id; // 관리번호
  final String n; // 사업장명
  final String kind; // 업태구분명
  final String status; // 영업상태명
  final String road, jibun, rawTel;
  final int western, korean; // 양실수, 한실수
  final String licensed, modified; // 인허가일자, 최종수정시점
  final double area; // 소재지면적(㎡)
  final String
  source; // 'csv', 'api'(관광공사), 'survey'(숙소데이터), 'operator'(운영자 등록)

  /// 숙소데이터.csv 의 숙소ID (조사한 숙소만)
  String? surveyId;

  /// 운영자가 앱에서 등록한 숙소: 등록한 사람(DB 모드는 사용자 id, 시연 모드는 이메일)과 유형
  String? owner, fixedType;

  // 한국관광공사 TourAPI에서 채움
  String? contentId, image, apiCat;
  List<String>? photos;

  Stay({
    required this.id,
    required this.n,
    required this.kind,
    required this.status,
    required this.road,
    required this.jibun,
    required this.rawTel,
    required this.western,
    required this.korean,
    required this.licensed,
    required this.modified,
    required this.area,
    this.source = 'csv',
  });

  factory Stay.fromCsv(Map<String, String> r) => Stay(
    id: r['관리번호'] ?? '',
    n: (r['사업장명'] ?? '').trim(),
    kind: (r['업태구분명'] ?? '').trim(),
    status: (r['영업상태명'] ?? '').trim(),
    road: (r['도로명주소'] ?? '').trim(),
    jibun: (r['지번주소'] ?? '').trim(),
    rawTel: (r['전화번호'] ?? '').trim(),
    western: int.tryParse(r['양실수'] ?? '') ?? 0,
    korean: int.tryParse(r['한실수'] ?? '') ?? 0,
    licensed: r['인허가일자'] ?? '',
    modified: r['최종수정시점'] ?? '',
    area: double.tryParse((r['소재지면적'] ?? '').replaceAll(',', '')) ?? 0,
  );

  bool get open => status.startsWith('영업');
  StayPolicy? get policy => policies[n] ?? surveyPolicies[n];

  /// 직접 넣은 사진 (assets/photos/)
  List<String> get assetPhotos =>
      localPhotos[surveyId ?? ''] ??
      localPhotos[n] ??
      localPhotos[id] ??
      const [];

  /// 시연용 AI 생성 이미지. 실제 사진이 없을 때만 쓴다.
  /// [StayDb.assignAiPhotos]가 목록 순서대로 나눠 주어 이웃한 숙소끼리 겹치지 않는다.
  String? aiPhoto;

  /// AI 이미지를 나눠 준 순서 (객실 썸네일을 숙소마다 다르게 고를 때 쓴다)
  int aiRank = 0;

  /// 객실 사진 2장 (assets/photos/rooms/). 상세 화면 갤러리와 객실 선택 썸네일에 쓴다.
  List<String> aiRooms = const [];

  /// 욕실 사진 1장 (assets/photos/bathrooms/). 상세 화면 갤러리 마지막 장.
  String? aiBath;

  /// 상세 화면에 넘겨 볼 AI 이미지: 대표 사진 + 객실 사진 + 욕실 사진
  List<String> get aiGallery => [?aiPhoto, ...aiRooms, ?aiBath];

  int get roomCount => western + korean;

  /// 판정: 운영자 정책이 있으면 그 값, 없으면 추가 확인 필요.
  V get v => open ? (policy?.v ?? V.pe) : V.no;

  /// 판정 사유
  String get r =>
      !open ? '폐업한 숙소예요' : policy?.reason ?? '운영자 정책 미등록 · 숙소에 직접 확인이 필요해요';

  /// 시설·객실 태그
  String get f {
    if (policy != null && policy!.facilities.isNotEmpty) {
      return policy!.facilities;
    }
    final t = [if (western > 0) '양실 $western', if (korean > 0) '한실 $korean'];
    return t.isEmpty ? kind : t.join(' · ');
  }

  /// 앱에서 쓰는 숙소 유형
  String get type {
    if (fixedType != null) return fixedType!;
    final c = apiCat ?? '';
    if (n.contains('풀빌라')) return '풀빌라';
    if (n.contains('게스트') || kind.contains('호스텔') || c == 'B02011100') {
      return '게스트하우스';
    }
    if (n.contains('펜션') || c == 'B02010700') return '펜션';
    if (n.contains('호텔') || kind.contains('호텔') || c == 'B02010100') {
      return '호텔';
    }
    if (kind.contains('콘도') || c == 'B02010500') return '리조트';
    if (n.contains('모텔') ||
        kind == '여관업' ||
        kind == '여인숙업' ||
        kind == '모텔' ||
        c == 'B02010900') {
      return '모텔·여관';
    }
    return '기타';
  }

  /// '강릉시 강문동' 처럼 짧은 위치.
  String get loc {
    if (jibun.isEmpty) {
      // 도로명 주소의 '(강문동)' 같은 괄호 안 동 이름
      final m = RegExp(r'\(([^,()]+?(?:동|읍|면|리))').firstMatch(road);
      if (m != null) return '강릉시 ${m.group(1)}';
    }
    final src = jibun.isNotEmpty ? jibun : road;
    final w = src.split(RegExp(r'\s+'));
    final i = w.indexOf('강릉시');
    if (i >= 0 && i + 1 < w.length) return '강릉시 ${w[i + 1]}';
    return '강릉시';
  }

  /// 읍·면·동 (검색 지역)
  String get dong => loc.replaceFirst('강릉시 ', '');

  String get addr => road.isNotEmpty ? road : jibun;

  /// 033-644-2277 형식
  String get tel => fmtTel(rawTel);

  /// 1박 요금 (정책이 있으면 운영자 입력값, 없으면 업태별 평균 추정).
  int get price {
    if (policy?.price != null) return policy!.price!;
    final base = switch (kind) {
      '관광호텔' => 120000,
      '일반호텔' => 85000,
      '휴양콘도미니엄업' => 110000,
      '숙박업(생활)' => 70000,
      '콘도미니엄' || '서비스드레지던스' => 100000,
      '펜션' || '한옥' => 90000,
      '모텔' => 55000,
      '게스트하우스' || '유스호스텔' || '민박' || '홈스테이' => 40000,
      '여관업' => 50000,
      '여인숙업' => 35000,
      _ => 60000,
    };
    return base + (id.hashCode.abs() % 5) * 5000;
  }

  String get p => won(price);
  bool get priceEstimated => policy?.price == null;

  /// 확인 점수 항목. 영업상태·인원은 공공데이터, 나머지는 운영자 정책.
  List<(String, int)> get scores => [
    ('영업상태', open ? 20 : 0),
    ('정책 최신성', policy?.fresh ?? 0),
    ('서류 명확성', policy?.docs ?? 0),
    ('인원 적합성', roomCount > 0 ? 20 : 10),
    ('취소조건', policy?.cancel ?? 0),
  ];

  int get s => scores.fold(0, (a, x) => a + x.$2);

  /// 공공데이터의 양실·한실 수로 만든 객실 유형.
  /// 정책(최대 인원)이 바뀌면 바로 반영되도록 매번 만든다.
  List<Room> get rooms => _rooms();

  List<Room> _rooms() {
    final base = price;
    final list = <Room>[
      if (western > 0 || korean == 0)
        Room(
          n: western > 0 ? '양실 (침대)' : '스탠다드',
          t: type == '풀빌라' ? 'pool' : 'bed',
          z: '26㎡',
          bd: '퀸 1 · 싱글 1',
          b: 2,
          m: policy?.maxPeople ?? 4,
          price: base,
          am: western > 0 ? '양실 $western실 · 에어컨 · 욕실' : '에어컨 · 욕실',
          pal: const [Color(0xFFEEF3F8), Color(0xFFD2BD97), Color(0xFF4F7AA3)],
        ),
      if (korean > 0)
        Room(
          n: '한실 (온돌)',
          t: 'ondol',
          z: '33㎡',
          bd: '온돌 침구 6채',
          b: 4,
          m: policy?.maxPeople ?? 6,
          price: base + 15000,
          am: '한실 $korean실 · 취사 · 에어컨',
          pal: const [Color(0xFFF1E5D0), Color(0xFFCFA56A), Color(0xFF8A5A2B)],
        ),
    ];
    return list;
  }
}

String won(int v) =>
    v.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');

String fmtTel(String t) {
  final d = t.replaceAll(RegExp(r'\D'), '');
  if (d.isEmpty ||
      RegExp(r'^0+$').hasMatch(d.substring(3.clamp(0, d.length)))) {
    return '';
  }
  if (d.startsWith('02')) {
    return d.length == 10
        ? '02-${d.substring(2, 6)}-${d.substring(6)}'
        : '02-${d.substring(2, 5)}-${d.substring(5)}';
  }
  if (d.length == 11) {
    return '${d.substring(0, 3)}-${d.substring(3, 7)}-${d.substring(7)}';
  }
  if (d.length == 10) {
    return '${d.substring(0, 3)}-${d.substring(3, 6)}-${d.substring(6)}';
  }
  return d;
}

// ───────────────────────── 저장소 ─────────────────────────

const csvAsset = 'assets/data/gangneung_lodging.csv';
const surveyAsset = 'assets/data/stay_survey.csv';

/// 공공데이터 CSV에서 읽은 숙소 전체.
class StayDb {
  static List<Stay> all = [];
  static List<Stay> _open = [];

  static Future<void> load([AssetBundle? bundle]) async {
    if (all.isNotEmpty) return;
    final b = bundle ?? rootBundle;
    loadCsv(await b.loadString(csvAsset));
    loadSurvey(await b.loadString(surveyAsset));
    await loadLocalPhotos(b);
  }

  static int surveyMatched = 0, surveyAdded = 0;

  /// 숙소데이터.csv (청소년 투숙 정책 조사)를 붙인다.
  static void loadSurvey(String text) {
    final (m, a) = applySurvey(all, parseSurvey(text));
    surveyMatched = m;
    surveyAdded = a;
    sort();
  }

  /// 운영자가 등록한 숙소를 목록에 넣는다 (같은 id가 있으면 바꾼다).
  static void putRegistered(List<Stay> list) {
    final ids = {for (final s in list) s.id};
    all.removeWhere((s) => s.source == 'operator' && ids.contains(s.id));
    all.addAll(list);
    sort();
    assignAiPhotos();
  }

  /// 조사 데이터를 떼어 낸다 (공공데이터만으로 시험할 때).
  static void clearSurvey() {
    all.removeWhere((s) => s.source == 'survey');
    for (final s in all) {
      s.surveyId = null;
    }
    surveyPolicies.clear();
    surveyMatched = surveyAdded = 0;
    sort();
  }

  /// assets/photos/ 의 사진 파일을 이름(숙소ID·사업장명)별로 모은다.
  static Future<void> loadLocalPhotos(AssetBundle b) async {
    localPhotos.clear();
    try {
      final m = await AssetManifest.loadFromAssetBundle(b);
      final re = RegExp(
        r'^assets/photos/(.+?)(?:_\d+)?\.(jpe?g|png|webp)$',
        caseSensitive: false,
      );
      final files = m.listAssets().where(re.hasMatch).toList()..sort();
      for (final f in files) {
        final key = Uri.decodeComponent(re.firstMatch(f)!.group(1)!);
        localPhotos.putIfAbsent(key, () => []).add(f);
      }
      // 유형별 AI 이미지 묶음
      aiPools.clear();
      for (final f in files.where(
        (f) => f.startsWith('assets/photos/types/'),
      )) {
        final stem = Uri.decodeComponent(
          f.split('/').last,
        ).toLowerCase().replaceFirst(RegExp(r'^\d+_'), '');
        for (final e in aiPoolPrefixes.entries) {
          if (e.value.any(stem.startsWith)) {
            aiPools.putIfAbsent(e.key, () => []).add(f);
          }
        }
      }
      // 객실(방) 사진 폴더: 따로 모아 두고 숙소 갤러리의 객실 사진으로 먼저 쓴다
      roomPhotos
        ..clear()
        ..addAll(files.where((f) => f.startsWith('assets/photos/rooms/')));
      // 욕실 사진 폴더: 숙소마다 1장씩
      bathPhotos
        ..clear()
        ..addAll(files.where((f) => f.startsWith('assets/photos/bathrooms/')));
    } catch (_) {}
    assignAiPhotos();
  }

  /// AI 이미지를 나눠 준다.
  /// 학생 앱에 보이는 숙소(운영자가 있는 숙소)를 먼저 나눠서 그 숙소들끼리는 사진이
  /// 겹치지 않게 하고, 숙소마다 대표 사진 1장 + 객실 사진 2장을 준다.
  /// 나머지 숙소는 남은 사진 중 덜 쓰인 것부터, 바로 앞 숙소들과 겹치지 않게 준다.
  static void assignAiPhotos() {
    bool first(Stay s) => s.source == 'operator' || demoStayNames.contains(s.n);
    final order = [
      ..._open.where(first),
      ..._open.where((s) => !first(s)),
      ...all.where((s) => !s.open),
    ];
    final used = <String, int>{};
    final recent = <String>[];
    // fresh: 앞 숙소들이 쓴 사진은 고르지 않는다 (없으면 null)
    String? pick(List<String> pool, Set<String> mine, {bool fresh = false}) {
      String? best;
      var bestScore = 1 << 30;
      for (final p in pool) {
        if (mine.contains(p) || (fresh && recent.contains(p))) continue;
        final score = (recent.contains(p) ? 1 << 20 : 0) + (used[p] ?? 0);
        if (score < bestScore) {
          bestScore = score;
          best = p;
        }
      }
      if (best != null) {
        used[best] = (used[best] ?? 0) + 1;
        mine.add(best);
      }
      return best;
    }

    final rooms = aiPools['객실'] ?? const <String>[];
    for (var i = 0; i < order.length; i++) {
      final s = order[i]..aiRank = i;
      final pool = aiPools[s.type] ?? aiPools['기타'] ?? const <String>[];
      final mine = <String>{};
      s.aiPhoto = pick(pool, mine);
      if (s.aiPhoto == null) {
        s.aiRooms = const [];
        s.aiBath = null;
        continue;
      }
      // 객실 사진 2장 더 (앞 숙소들과 안 겹치게): rooms/ 폴더 사진을 먼저 쓰고,
      // 모자라면 types/ 의 객실 사진·같은 유형 사진으로 채운다
      final ownRooms = roomPhotosFor(s.type);
      final more = {...rooms, ...pool}.toList();
      // 같은 유형 방 사진 → 아무 방 사진 순으로 '아직 안 쓴' 것을 먼저 고른다
      final extra = [
        for (var k = 0; k < 2; k++)
          ?(roomPhotos.isEmpty
              ? pick(more, mine)
              : pick(ownRooms, mine, fresh: true) ??
                    pick(roomPhotos, mine, fresh: true) ??
                    pick(roomPhotos, mine)),
      ];
      s.aiRooms = extra;
      // 욕실 1장: 앞 숙소들이 안 쓴 것 먼저, 다 썼으면 덜 쓴 것
      s.aiBath = pick(bathPhotos, mine, fresh: true) ?? pick(bathPhotos, mine);
      recent.addAll(s.aiGallery);
      // 학생 앱에 보이는 숙소끼리는 한 번 쓴 사진을 다시 쓰지 않도록 넓게 기억한다
      while (recent.length > (first(s) ? 60 : 24)) {
        recent.removeAt(0);
      }
    }
  }

  static void loadCsv(String text) {
    final rows = parseCsv(text);
    final head = rows.first.map((h) => h.trim()).toList();
    all = [
      for (final r in rows.skip(1))
        Stay.fromCsv({
          for (var i = 0; i < head.length && i < r.length; i++) head[i]: r[i],
        }),
    ]..removeWhere((s) => s.n.isEmpty);
    sort();
  }

  /// 정책 숙소 → 사진 있는 숙소 → 점수·객실 수 순.
  static void sort() {
    _open = all.where((s) => s.open).toList()
      ..sort((a, b) {
        int k(Stay s) => s.policy != null ? 0 : (s.image != null ? 1 : 2);
        final c = k(a).compareTo(k(b));
        if (c != 0) return c;
        final d = b.s.compareTo(a.s);
        if (d != 0) return d;
        return b.roomCount.compareTo(a.roomCount);
      });
  }

  static List<Stay> get open => _open;
  static int get csvCount => all.where((s) => s.source == 'csv').length;
  static int get apiCount => all.length - csvCount;
  static int get closedCount => all.where((s) => !s.open).length;

  /// 관광공사에서 추가한 숙소를 빼고 CSV 상태로 되돌린다.
  static void resetApi() {
    all.removeWhere((s) => s.source == 'api');
    for (final s in all) {
      s
        ..contentId = null
        ..image = null
        ..apiCat = null
        ..photos = null;
    }
    sort();
  }
}

List<Stay> get stays => StayDb.open;

Stay stayById(String id) => stays.firstWhere((s) => s.id == id);

/// 운영자가 앱에서 숙소를 등록할 때 고르는 유형
const registerTypes = ['펜션', '호텔', '모텔·여관', '게스트하우스', '풀빌라', '리조트', '기타'];

/// 운영자 등록 숙소 (DB stays 행 또는 시연 모드 입력값)
Stay registeredStay({
  required String id,
  required String name,
  required String type,
  required String address,
  required String tel,
  required int rooms,
  String? owner,
}) =>
    Stay(
        id: 'op-$id',
        n: name.trim(),
        kind: type == '모텔·여관' ? '모텔' : type,
        status: '영업/정상',
        road: address.trim(),
        jibun: '',
        rawTel: tel.trim(),
        western: rooms,
        korean: 0,
        licensed: '',
        modified: '',
        area: 0,
        source: 'operator',
      )
      ..owner = owner
      ..fixedType = registerTypes.contains(type) ? type : '기타';
Stay? stayByName(String n) => stays.where((s) => s.n == n).firstOrNull;

/// 메인 추천 숙소
const featuredName = '경포비치호텔';

/// 시연용 운영자 계정이 맡을 수 있는 숙소 (모두 강릉 공공데이터에 있는 숙소)
/// 시연 운영자: (이름, 이메일, 맡은 숙소). 숙소데이터에서 입실 가능·조건부 숙소를
/// 유형이 섞이게 골랐다. DB 모드 계정도 같은 이메일로 만든다 (비밀번호 stay1234).
const demoOperators = [
  ('김사장', 'gyeongpo@mail.com', featuredName),
  ('이사장', 'yaja@mail.com', '호텔야자 강릉역점'),
  ('박지훈', 'op1@stay.check', '씨마크호텔'),
  ('최유진', 'op2@stay.check', '강릉관광호텔'),
  ('정민수', 'op3@stay.check', '호텔주노'),
  ('강서윤', 'op4@stay.check', '썬옥(SUNOK)'),
  ('조현우', 'op5@stay.check', '강릉솔게스트하우스'),
  ('윤지아', 'op6@stay.check', '아미카사펜션'),
  ('장도현', 'op7@stay.check', '산타비치펜션'),
  ('임하은', 'op8@stay.check', '크레도펜션'),
  ('한승민', 'op9@stay.check', '더강문풀빌라'),
  ('오수아', 'op10@stay.check', '그린피스모텔'),
];

/// 시연용 운영자 계정이 맡는 숙소 (모두 강릉 공공데이터에 있는 숙소)
final demoStayNames = [for (final o in demoOperators) o.$3];

const inquiryQuestions = [
  '보호자 미동행 고등학생 숙박 가능 여부',
  '보호자 동의서 필요 여부와 양식',
  '취소·환불 규정',
];

/// 생년월일(YYYYMMDD)로 만 나이 계산. 형식이 틀리면 -1.
int ageOf(String v, [DateTime? now]) {
  if (!RegExp(r'^\d{8}$').hasMatch(v)) return -1;
  final y = int.parse(v.substring(0, 4)),
      m = int.parse(v.substring(4, 6)),
      d = int.parse(v.substring(6));
  if (m < 1 || m > 12 || d < 1 || d > 31) return -1;
  final n = now ?? DateTime.now();
  var a = n.year - y;
  if (n.month < m || (n.month == m && n.day < d)) a--;
  return a;
}

/// 생년월일 앞 6자리(YYMMDD)로 만 나이 계산. 형식이 틀리면 -1.
int ageOf6(String v, [DateTime? now]) {
  if (!RegExp(r'^\d{6}$').hasMatch(v)) return -1;
  final n = now ?? DateTime.now();
  final yy = int.parse(v.substring(0, 2));
  final century = yy > n.year % 100 ? 1900 : 2000;
  return ageOf('${century + yy}${v.substring(2)}', n);
}

String fmtTime(int s) => '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
