import '../data.dart';
import 'tour_api.dart' show normAddr, normName;

/// 숙소데이터.csv: 숙소마다 직접 문의해 받은 청소년 투숙 정책 조사 결과.
///
/// 열: 숙소ID, 지역, 업종, 사업장명, 주소, 전화번호, 이메일, 영업상태,
///     미성년자 투숙(보호자 X), 동의서 필요, 보호자 통화 필요, 신분증 확인,
///     객실분리시 단체투숙, 최대 인원, 환불규정 안내받음, 마지막 확인일,
///     사업자 답변 원문, 판정
/// 값: O / X / 미확인 / -(해당 없음)
class SurveyRow {
  final Map<String, String> r;
  SurveyRow(this.r);

  String operator [](String k) => (r[k] ?? '').trim();

  String get id => this['숙소ID'];
  String get name => this['사업장명'];
  String get addr => this['주소'];

  bool yes(String k) => this[k] == 'O';
  bool known(String k) => this[k] == 'O' || this[k] == 'X';

  V get v => switch (this['판정']) {
    '입실 가능' => V.ok,
    '조건부 가능' => V.co,
    '불가능' => V.no,
    _ => V.pe,
  };

  /// 제출해야 하는 서류
  List<String> get docs => [
    if (yes('동의서 필요')) '보호자 동의서',
    if (yes('신분증 확인')) '신분증',
  ];

  int? get maxPeople => int.tryParse(this['최대 인원']);

  /// 2026-11-16 → 11.16
  String get checked {
    final m = RegExp(r'^\d{4}-(\d{2})-(\d{2})').firstMatch(this['마지막 확인일']);
    return m == null ? '' : '${m.group(1)}.${m.group(2)}';
  }

  String get reason {
    final d = docs.join('·');
    final need = [
      if (d.isNotEmpty) '$d 제출',
      if (yes('보호자 통화 필요')) '보호자 통화 확인',
    ].join(' + ');
    return switch (v) {
      V.no => '미성년자 단독 투숙을 받지 않아요',
      V.pe => '숙소에 문의했고 답변을 기다리는 중이에요',
      V.ok => d.isEmpty ? '보호자 미동행 입실 가능' : '$d 제출 시 입실 가능',
      V.co => need.isEmpty ? '조건부 입실 가능' : '$need 시 입실 가능',
    };
  }

  String get summary {
    if (v == V.pe) {
      final a = this['사업자 답변 원문'];
      return a.isEmpty || a.startsWith('(')
          ? '아직 숙소 답변이 없어요. 예약 전에 숙소에 직접 확인해 주세요.'
          : '숙소 답변: "$a"';
    }
    final parts = <String>[
      if (this['사업자 답변 원문'].isNotEmpty && !this['사업자 답변 원문'].startsWith('('))
        '숙소 답변: "${this['사업자 답변 원문']}"',
      if (v != V.no) ...[
        if (known('보호자 통화 필요'))
          yes('보호자 통화 필요') ? '보호자와 통화로 확인해요.' : '보호자 통화는 필요 없어요.',
        if (maxPeople != null) '한 객실 최대 $maxPeople명이에요.',
        if (known('객실분리시 단체투숙'))
          yes('객실분리시 단체투숙') ? '객실을 나누면 단체 투숙도 가능해요.' : '객실을 나눠도 단체 투숙은 안 돼요.',
        if (known('환불규정 안내받음'))
          yes('환불규정 안내받음')
              ? '취소·환불 규정을 안내받았어요.'
              : '취소·환불 규정은 결제 전에 숙소에 꼭 확인해 주세요.',
      ],
    ];
    return parts.join(' ');
  }

  StayPolicy toPolicy() {
    final pending = v == V.pe;
    return StayPolicy(
      v: v,
      reason: reason,
      summary: summary,
      checked: checked,
      // 정책 최신성: 확인일이 있으면 20, 없으면 0
      fresh: checked.isEmpty ? 0 : 20,
      // 서류 명확성: 동의서 필요 여부를 확인했으면 20
      docs: pending ? 0 : (known('동의서 필요') || v == V.no ? 20 : 10),
      // 취소조건: 환불 규정을 안내받았으면 20, 못 받았으면 10
      cancel: yes('환불규정 안내받음') ? 20 : (known('환불규정 안내받음') ? 10 : 0),
      requiredDocs: docs,
      maxPeople: maxPeople,
      splitRooms: known('객실분리시 단체투숙') ? yes('객실분리시 단체투숙') : null,
      source: 'survey',
    );
  }

  /// 공공데이터에 없는 숙소는 조사 데이터로 새로 만든다.
  Stay toStay() => Stay(
    id: id,
    n: name,
    kind: this['업종'],
    status: this['영업상태'] == '영업중' ? '영업/정상' : this['영업상태'],
    road: addr.startsWith('강릉시') ? '강원특별자치도 $addr' : addr,
    jibun: '',
    rawTel: this['전화번호'].split('/').first.trim(),
    western: 0,
    korean: 0,
    licensed: '',
    modified: this['마지막 확인일'],
    area: 0,
    source: 'survey',
  );
}

List<SurveyRow> parseSurvey(String text) {
  final rows = parseCsv(text);
  if (rows.isEmpty) return [];
  final head = rows.first.map((h) => h.replaceAll('﻿', '').trim()).toList();
  return [
    for (final r in rows.skip(1))
      SurveyRow({
        for (var i = 0; i < head.length && i < r.length; i++) head[i]: r[i],
      }),
  ].where((s) => s.name.isNotEmpty).toList();
}

/// 조사 결과를 숙소에 붙인다.
/// 이름(그대로 → 정규화) → 주소 순으로 영업 중인 공공데이터 숙소와 맞추고,
/// 맞는 숙소가 없으면 새 숙소로 추가한다. 돌려주는 값: (매칭, 새로 추가)
(int, int) applySurvey(List<Stay> all, List<SurveyRow> rows) {
  final open = all.where((s) => s.open).toList();
  final byName = <String, Stay>{}, byNorm = <String, Stay>{};
  final byAddr = <String, List<Stay>>{};
  for (final s in open) {
    byName.putIfAbsent(s.n, () => s);
    byNorm.putIfAbsent(normName(s.n), () => s);
    if (s.road.isNotEmpty) {
      byAddr.putIfAbsent(normAddr(_noProvince(s.road)), () => []).add(s);
    }
  }
  surveyPolicies.clear();
  final seen = <String, SurveyRow>{};
  var matched = 0, added = 0;
  for (final row in rows) {
    var s = byName[row.name] ?? byNorm[normName(row.name)];
    if (s == null) {
      final c = byAddr[normAddr(_noProvince(row.addr))];
      if (c != null && c.length == 1) s = c.first;
    }
    if (s == null) {
      s = row.toStay();
      all.add(s);
      added++;
    } else {
      matched++;
    }
    // 같은 숙소가 두 번 조사됐으면 마지막 확인일이 더 늦은 쪽을 쓴다.
    final prev = seen[s.n];
    if (prev != null && prev['마지막 확인일'].compareTo(row['마지막 확인일']) > 0) {
      continue;
    }
    seen[s.n] = row;
    s.surveyId = row.id;
    surveyPolicies[s.n] = row.toPolicy();
  }
  return (matched, added);
}

String _noProvince(String a) =>
    a.replaceAll('강원특별자치도', '').replaceAll('강원도', '').trim();
