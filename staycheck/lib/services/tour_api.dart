import 'dart:convert';

import 'package:http/http.dart' as http;

import '../data.dart';

/// 공공데이터포털 · 한국관광공사 국문 관광정보 서비스 (KorService2).
///
/// 키는 코드에 넣지 않고 실행할 때 넘긴다:
///   flutter run --dart-define=TOUR_API_KEY=발급받은_일반_인증키
/// 또는 api_keys.json 에 {"TOUR_API_KEY": "..."} 를 두고
///   flutter run --dart-define-from-file=api_keys.json
class TourApi {
  static const _key = String.fromEnvironment('TOUR_API_KEY');
  static const base = 'https://apis.data.go.kr/B551011/KorService2';

  /// 강원특별자치도(32) 강릉시(1): 예전 지역 코드. 이제 이걸로는 일부만 나온다.
  static const areaCode = '32', sigunguCode = '1';

  /// 강원특별자치도(51) 강릉시(150): 법정동 코드. KorService2는 이 코드로 찾아야
  /// 강릉 숙소가 다 나온다 (예전 코드 17곳 → 법정동 코드 198곳).
  static const lDongRegnCd = '51', lDongSignguCd = '150';

  final String key;
  final http.Client client;

  TourApi({String? key, http.Client? client})
    : key = _normalizeKey(key ?? _key),
      client = client ?? http.Client();

  bool get enabled => key.isNotEmpty;

  /// 포털의 '인코딩' 키를 넣어도 두 번 인코딩되지 않게 디코딩해 둔다.
  static String _normalizeKey(String k) {
    final t = k.trim();
    if (!t.contains('%')) return t;
    try {
      return Uri.decodeComponent(t);
    } catch (_) {
      return t;
    }
  }

  Future<List<Map<String, dynamic>>> _get(
    String op,
    Map<String, String> params,
  ) async {
    final uri = Uri.parse('$base/$op').replace(
      queryParameters: {
        'serviceKey': key,
        'MobileOS': 'ETC',
        'MobileApp': 'StayCheck',
        '_type': 'json',
        ...params,
      },
    );
    final res = await client.get(uri).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) {
      throw TourApiException('HTTP ${res.statusCode}');
    }
    final body = utf8.decode(res.bodyBytes);
    final Object? j;
    try {
      j = jsonDecode(body);
    } on FormatException {
      // 키 오류 등은 XML로 온다.
      final m = RegExp(
        r'<returnAuthMsg>([^<]+)</returnAuthMsg>|<resultMsg>([^<]+)</resultMsg>',
      ).firstMatch(body);
      throw TourApiException(m?.group(1) ?? m?.group(2) ?? '응답 형식 오류');
    }
    return parseItems(j);
  }

  /// response.body.items.item 을 목록으로 꺼낸다 (결과가 없으면 items가 빈 문자열).
  static List<Map<String, dynamic>> parseItems(Object? j) {
    if (j is! Map) throw TourApiException('응답 형식 오류');
    final r = j['response'];
    if (r is! Map) {
      // 키 오류: {"OpenAPI_ServiceResponse":{"cmmMsgHeader":{"returnAuthMsg":…}}}
      final h = (j['OpenAPI_ServiceResponse'] as Map?)?['cmmMsgHeader'];
      final msg = h is Map ? (h['returnAuthMsg'] ?? h['errMsg']) : null;
      throw TourApiException('${msg ?? j['resultMsg'] ?? '응답 형식 오류'}');
    }
    final h = r['header'];
    if (h is Map && h['resultCode'] != '0000') {
      throw TourApiException('${h['resultMsg']}');
    }
    final items = (r['body'] as Map?)?['items'];
    if (items is! Map) return [];
    final it = items['item'];
    if (it is List) return it.whereType<Map<String, dynamic>>().toList();
    if (it is Map<String, dynamic>) return [it];
    return [];
  }

  /// 강릉시 숙박 목록 (searchStay2). 법정동 코드로 찾고, 예전 지역 코드로만
  /// 나오는 숙소가 있으면 합친다 (contentId 로 중복 제거).
  Future<List<TourStay>> searchStay({int rows = 500}) async {
    final out = <String, TourStay>{};
    for (final region in [
      {'lDongRegnCd': lDongRegnCd, 'lDongSignguCd': lDongSignguCd},
      {'areaCode': areaCode, 'sigunguCode': sigunguCode},
    ]) {
      for (var page = 1; page <= 4; page++) {
        final items = await _get('searchStay2', {
          'numOfRows': '$rows',
          'pageNo': '$page',
          'arrange': 'C',
          ...region,
        });
        for (final t in items.map(TourStay.fromJson)) {
          out.putIfAbsent(t.contentId, () => t);
        }
        if (items.length < rows) break;
      }
    }
    return out.values.toList();
  }

  /// 숙소 사진 목록 (detailImage2)
  Future<List<String>> images(String contentId) async {
    final items = await _get('detailImage2', {
      'contentId': contentId,
      'imageYN': 'Y',
      'numOfRows': '20',
      'pageNo': '1',
    });
    return [
      for (final i in items)
        if ('${i['originimgurl'] ?? ''}'.isNotEmpty)
          https('${i['originimgurl']}'),
    ];
  }
}

class TourApiException implements Exception {
  final String message;
  TourApiException(this.message);
  @override
  String toString() => message;
}

/// 안드로이드는 평문 http 이미지를 막으므로 https로 바꾼다.
String https(String u) => u.replaceFirst(RegExp(r'^http://'), 'https://');

class TourStay {
  final String contentId, title, addr, tel, image, cat3;
  final String addr2, modified;
  const TourStay({
    required this.contentId,
    required this.title,
    required this.addr,
    required this.tel,
    required this.image,
    required this.cat3,
    this.addr2 = '',
    this.modified = '',
  });

  factory TourStay.fromJson(Map<String, dynamic> j) => TourStay(
    contentId: '${j['contentid'] ?? ''}',
    title: '${j['title'] ?? ''}',
    addr: '${j['addr1'] ?? ''}',
    tel: '${j['tel'] ?? ''}',
    image: https('${j['firstimage'] ?? ''}'),
    cat3: '${j['cat3'] ?? ''}',
    addr2: '${j['addr2'] ?? ''}',
    modified: _time('${j['modifiedtime'] ?? ''}'),
  );

  /// 20250101120000 → 2025-01-01 12:00:00
  static String _time(String t) => t.length < 14
      ? ''
      : '${t.substring(0, 4)}-${t.substring(4, 6)}-${t.substring(6, 8)} '
            '${t.substring(8, 10)}:${t.substring(10, 12)}:${t.substring(12, 14)}';
}

/// 이름 비교용: 공백·괄호·기호를 빼고 소문자로.
String normName(String s) => s
    .toLowerCase()
    .replaceAll(RegExp(r'\(.*?\)'), '')
    .replaceAll(RegExp(r'[\s\-_·.,&\[\]()]'), '')
    .replaceAll('강릉시', '')
    .replaceAll('강릉', '');

/// 주소 비교용: '(강문동)'·', 건물명' 부분을 빼고 공백 제거.
String normAddr(String s) => s
    .replaceAll(RegExp(r'\(.*?\)'), '')
    .split(',')
    .first
    .replaceAll('강원도', '강원특별자치도')
    .replaceAll(RegExp(r'\s+'), '');

/// 관광공사 숙박 분류(cat3) → 업태 이름
const tourKinds = {
  'B02010100': '관광호텔',
  'B02010500': '콘도미니엄',
  'B02010600': '유스호스텔',
  'B02010700': '펜션',
  'B02010900': '모텔',
  'B02011000': '민박',
  'B02011100': '게스트하우스',
  'B02011200': '홈스테이',
  'B02011300': '서비스드레지던스',
  'B02011600': '한옥',
};

/// 관광공사 숙박을 CSV 숙소와 합친다.
/// - 강릉시 주소인 숙소만 쓴다.
/// - CSV에 이미 있는 숙소(이름 또는 주소+이름 일부가 같은 곳)는 CSV 데이터를 그대로 두고
///   CSV에 없는 사진만 붙인다.
/// - CSV에 없는 숙소는 새 숙소로 [stays]에 추가한다.
/// 돌려주는 값: (CSV와 겹친 수, 새로 추가한 수)
(int, int) mergeTourStays(List<Stay> stays, List<TourStay> tour) {
  final byAddr = <String, Stay>{};
  final byName = <String, Stay>{};
  for (final s in stays) {
    if (s.road.isNotEmpty) byAddr.putIfAbsent(normAddr(s.road), () => s);
    byName.putIfAbsent(normName(s.n), () => s);
  }
  var dup = 0, added = 0;
  for (final t in tour) {
    if (t.title.trim().isEmpty || !t.addr.contains('강릉')) continue;
    final nn = normName(t.title);
    var s = byName[nn];
    if (s == null && t.addr.isNotEmpty) {
      final cand = byAddr[normAddr(t.addr)];
      // 같은 건물에 여러 숙소가 있을 수 있어 이름 일부가 겹칠 때만 같은 곳으로 본다.
      if (cand != null) {
        final cn = normName(cand.n);
        if (nn.length >= 2 &&
            (cn.contains(nn) || nn.contains(cn) || _overlap(cn, nn) >= 3)) {
          s = cand;
        }
      }
    }
    if (s != null) {
      // 중복: CSV 데이터 우선 (사진만 보탠다)
      if (s.source == 'csv') dup++;
      if (s.contentId == null) {
        s.contentId = t.contentId;
        s.apiCat = t.cat3;
        if (t.image.isNotEmpty) s.image = https(t.image);
      }
      continue;
    }
    final n =
        Stay(
            id: 'tour-${t.contentId}',
            n: t.title.trim(),
            kind: tourKinds[t.cat3] ?? '숙박',
            status: '영업/정상',
            road: [t.addr, t.addr2].where((x) => x.isNotEmpty).join(' '),
            jibun: '',
            rawTel: t.tel,
            western: 0,
            korean: 0,
            licensed: '',
            modified: t.modified,
            area: 0,
            source: 'api',
          )
          ..contentId = t.contentId
          ..apiCat = t.cat3
          ..image = t.image.isEmpty ? null : https(t.image);
    stays.add(n);
    byName[nn] = n;
    if (t.addr.isNotEmpty) byAddr.putIfAbsent(normAddr(t.addr), () => n);
    added++;
  }
  return (dup, added);
}

/// 두 문자열의 가장 긴 공통 부분 문자열 길이.
int _overlap(String a, String b) {
  var best = 0;
  for (var i = 0; i < a.length; i++) {
    for (var j = 0; j < b.length; j++) {
      var k = 0;
      while (i + k < a.length && j + k < b.length && a[i + k] == b[j + k]) {
        k++;
      }
      if (k > best) best = k;
    }
  }
  return best;
}
