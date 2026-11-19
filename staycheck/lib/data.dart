import 'package:flutter/material.dart';

import 'theme.dart';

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

class Stay {
  final String id, n, r, f, p;
  final V v;
  final int s;
  const Stay(this.id, this.n, this.v, this.r, this.f, this.s, this.p);
}

class Room {
  final String n, t, z, bd, p, am;
  final int b, m;
  final List<Color> pal;
  const Room({
    required this.n,
    required this.t,
    required this.z,
    required this.bd,
    required this.b,
    required this.m,
    required this.p,
    required this.am,
    required this.pal,
  });
}

const stays = [
  Stay('a', 'A펜션', V.ok, '동의서·신분증 사본 제출 시 입실 가능', '수영장 · 취사', 90, '75,000'),
  Stay(
    'd',
    'D풀빌라',
    V.co,
    '보호자 전화 확인 필요 · 확인일 09.07',
    '수영장 · 바비큐',
    80,
    '80,000',
  ),
  Stay('c', 'C펜션', V.pe, '답변 대기 중 · 카카오톡 문의', '수영장', 20, '70,000'),
  Stay('b', 'B풀빌라', V.no, '보호자 동행 필수', '수영장', 0, '90,000'),
];

Stay stayById(String id) => stays.firstWhere((s) => s.id == id);

const loc = {'a': '가평군 청평면', 'd': '가평군 설악면', 'c': '가평군 가평읍', 'b': '가평군 북면'};
const stayType = {'a': '펜션', 'd': '풀빌라', 'c': '펜션', 'b': '풀빌라'};

const rooms = <String, List<Room>>{
  'a': [
    Room(
      n: '별채 온돌룸',
      t: 'ondol',
      z: '33㎡',
      bd: '온돌 침구 6채',
      b: 4,
      m: 6,
      p: '75,000',
      am: '취사 · 바비큐 · 에어컨',
      pal: [Color(0xFFF1E5D0), Color(0xFFCFA56A), Color(0xFF8A5A2B)],
    ),
    Room(
      n: '복층 스위트',
      t: 'loft',
      z: '46㎡',
      bd: '퀸 2 · 소파베드',
      b: 4,
      m: 6,
      p: '98,000',
      am: '취사 · 스파 욕조 · 테라스',
      pal: [Color(0xFFE8EEF2), Color(0xFFB98D5E), Color(0xFF6E5A48)],
    ),
  ],
  'd': [
    Room(
      n: '프라이빗 풀빌라',
      t: 'pool',
      z: '66㎡',
      bd: '퀸 2 · 침구 2채',
      b: 4,
      m: 6,
      p: '80,000',
      am: '개인 수영장 · 바비큐 · 노래방',
      pal: [Color(0xFFE6F3EE), Color(0xFFE9D9B8), Color(0xFF2F7F6F)],
    ),
    Room(
      n: '가든 스위트',
      t: 'bed',
      z: '40㎡',
      bd: '퀸 1 · 싱글 2',
      b: 3,
      m: 4,
      p: '120,000',
      am: '바비큐 · 정원 테라스',
      pal: [Color(0xFFF2EEF7), Color(0xFFC9B79C), Color(0xFF7B6AA8)],
    ),
  ],
  'c': [
    Room(
      n: '스탠다드 트윈',
      t: 'bed',
      z: '26㎡',
      bd: '싱글 2',
      b: 2,
      m: 4,
      p: '70,000',
      am: '수영장 이용 · 취사',
      pal: [Color(0xFFEEF3F8), Color(0xFFD2BD97), Color(0xFF4F7AA3)],
    ),
    Room(
      n: '패밀리 온돌',
      t: 'ondol',
      z: '38㎡',
      bd: '온돌 침구 6채',
      b: 4,
      m: 6,
      p: '90,000',
      am: '수영장 이용 · 취사',
      pal: [Color(0xFFF3E9D8), Color(0xFFD2AB72), Color(0xFF9A6B3A)],
    ),
  ],
  'b': [
    Room(
      n: '풀빌라 디럭스',
      t: 'pool',
      z: '72㎡',
      bd: '퀸 2',
      b: 4,
      m: 6,
      p: '90,000',
      am: '개인 수영장 · 바비큐',
      pal: [Color(0xFFE9F1F5), Color(0xFFE2D3B0), Color(0xFF0F3D3A)],
    ),
    Room(
      n: '풀빌라 프리미엄',
      t: 'pool',
      z: '95㎡',
      bd: '킹 1 · 퀸 1',
      b: 4,
      m: 8,
      p: '130,000',
      am: '개인 수영장 · 자쿠지',
      pal: [Color(0xFFF1EFE9), Color(0xFFD9C9A3), Color(0xFF8A6A2F)],
    ),
  ],
};

const scoreBars = [
  ('영업상태', 20),
  ('정책 최신성', 10),
  ('서류 명확성', 20),
  ('인원 적합성', 20),
  ('취소조건', 20),
];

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

String fmtTime(int s) => '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
