import 'package:supabase_flutter/supabase_flutter.dart';

import '../state.dart' show Reservation;

/// Supabase 연결 (계정 · 찜 · 정책 · 문의).
///
/// 키는 코드에 넣지 않고 실행할 때 넘긴다:
///   flutter run --dart-define-from-file=api_keys.json
/// api_keys.json 에 SUPABASE_URL · SUPABASE_ANON_KEY 가 없으면
/// 앱은 지금처럼 메모리에만 저장하는 시연 모드로 돈다.
class Backend {
  static const url = String.fromEnvironment('SUPABASE_URL');
  static const key = String.fromEnvironment('SUPABASE_ANON_KEY');
  static bool get configured => url.isNotEmpty && key.isNotEmpty;

  /// 설정돼 있으면 Supabase를 초기화하고 Backend를, 아니면 null.
  static Future<Backend?> init() async {
    if (!configured) return null;
    await Supabase.initialize(url: url, publishableKey: key);
    return Backend(Supabase.instance.client);
  }

  final SupabaseClient db;
  Backend(this.db);

  GoTrueClient get auth => db.auth;
  String? get uid => auth.currentUser?.id;
  bool get signedIn => auth.currentSession != null;

  // ── 계정 ──

  Future<void> signIn(String email, String pw) =>
      auth.signInWithPassword(email: email.trim(), password: pw);

  Future<void> signUp(
    String name,
    String email,
    String pw, {
    String birth = '',
  }) async {
    final r = await auth.signUp(
      email: email.trim(),
      password: pw,
      // 생년월일은 인증 계정의 사용자 정보(user_metadata)에 둔다.
      data: {'name': name.trim(), if (birth.isNotEmpty) 'birth': birth},
    );
    if (r.session == null) {
      throw const AuthException('가입 확인 메일을 보냈어요. 메일의 링크를 누른 뒤 로그인해 주세요.');
    }
  }

  Future<void> signOut() => auth.signOut();

  /// 내 프로필: {id, email, name, role, stay_name}
  Future<Map<String, dynamic>?> myProfile() async {
    final id = uid;
    if (id == null) return null;
    return db.from('profiles').select().eq('id', id).maybeSingle();
  }

  /// 관리자: 운영자 목록
  Future<List<Map<String, dynamic>>> operators() =>
      db.from('profiles').select().eq('role', 'operator').order('created_at');

  /// 관리자: 운영자 계정 만들기.
  /// 관리자 세션이 바뀌지 않도록 저장하지 않는 별도 클라이언트로 가입시킨 뒤
  /// 관리자 권한 함수로 역할을 운영자로 바꾼다.
  Future<void> createOperator(
    String name,
    String email,
    String stay,
    String pw,
  ) async {
    final tmp = SupabaseClient(
      url,
      key,
      authOptions: const AuthClientOptions(
        autoRefreshToken: false,
        authFlowType: AuthFlowType.implicit,
      ),
    );
    try {
      await tmp.auth.signUp(
        email: email.trim(),
        password: pw,
        data: {'name': name.trim()},
      );
    } finally {
      await tmp.dispose();
    }
    await db.rpc(
      'set_operator',
      params: {'p_email': email.trim(), 'p_name': name.trim(), 'p_stay': stay},
    );
  }

  Future<void> removeOperator(String id) =>
      db.rpc('remove_operator', params: {'p_id': id});

  /// 운영자가 연결된 숙소 이름 (로그인 없이도 볼 수 있는 DB 함수)
  Future<List<String>> operatedStays() async {
    final r = await db.rpc('operated_stays');
    return [for (final x in (r as List)) '$x'];
  }

  // ── 운영자 등록 숙소 ──

  Future<List<Map<String, dynamic>>> registeredStays() =>
      db.from('stays').select().order('created_at');

  /// 숙소 등록 요청을 넣고 DB 행을 돌려준다 (status = pending).
  Future<Map<String, dynamic>> addStay({
    required String name,
    required String type,
    required String address,
    required String tel,
    required int rooms,
    String? claim,
  }) => db
      .from('stays')
      .insert({
        'name': name.trim(),
        'kind': type,
        'address': address.trim(),
        'tel': tel.trim(),
        'rooms': rooms,
        'claim': claim,
      })
      .select()
      .single();

  /// 관리자: 등록 요청 승인·반려
  Future<void> reviewStay(
    String id, {
    required bool approve,
    String reason = '',
  }) => db
      .from('stays')
      .update({
        'status': approve ? 'approved' : 'rejected',
        'reject_reason': approve ? null : reason.trim(),
        'reviewed_at': DateTime.now().toUtc().toIso8601String(),
      })
      .eq('id', id);

  // ── 예약 ──

  /// 내 예약 + (운영자) 내 숙소 예약. 볼 수 있는 범위는 DB 보안 규칙이 정한다.
  Future<List<Map<String, dynamic>>> reservations() =>
      db.from('reservations').select().order('check_in');

  Future<int> addReservation(Reservation r) async {
    final row = await db
        .from('reservations')
        .insert({
          'stay_id': r.stayId,
          'stay_name': r.stayName,
          'room': r.room,
          'check_in': r.checkIn.toIso8601String().substring(0, 10),
          'nights': r.nights,
          'guests': r.guests,
          'price': r.price,
        })
        .select('id')
        .single();
    return (row['id'] as num).toInt();
  }

  // ── 찜 ──

  Future<Set<String>> favorites() async {
    final rows = await db.from('favorites').select('stay_id');
    return {for (final r in rows) '${r['stay_id']}'};
  }

  Future<void> setFavorite(String stayId, bool on) async {
    if (on) {
      await db.from('favorites').upsert({'stay_id': stayId});
    } else {
      await db.from('favorites').delete().eq('stay_id', stayId);
    }
  }

  // ── 숙소 정책 ──

  Future<Map<String, Map<String, dynamic>>> policies() async {
    final rows = await db.from('stay_policies').select('stay_name, data');
    return {
      for (final r in rows)
        '${r['stay_name']}': Map<String, dynamic>.from(r['data'] as Map),
    };
  }

  Future<void> savePolicy(String stay, Map<String, dynamic> data) =>
      db.from('stay_policies').upsert({
        'stay_name': stay,
        'data': data,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });

  // ── 문의 ──

  Future<List<Map<String, dynamic>>> inquiries() =>
      db.from('inquiries').select().order('created_at', ascending: false);

  /// 새 문의를 넣고 DB가 붙인 id를 돌려준다.
  Future<int> addInquiry({
    required String stayId,
    required String stayName,
    required String room,
    required String body,
    required bool ai,
    required bool edited,
  }) async {
    final r = await db
        .from('inquiries')
        .insert({
          'stay_id': stayId,
          'stay_name': stayName,
          'room': room,
          'body': body,
          'ai': ai,
          'edited': edited,
        })
        .select('id')
        .single();
    return (r['id'] as num).toInt();
  }

  Future<void> answerInquiry(int id, String reply) => db
      .from('inquiries')
      .update({'answered': true, 'reply': reply})
      .eq('id', id);
}

/// Supabase 오류를 화면에 띄울 한국어 문구로.
String backendError(Object e) {
  if (e is AuthException) {
    final m = e.message.toLowerCase();
    if (m.contains('invalid login')) return '이메일 또는 비밀번호가 맞지 않아요';
    if (m.contains('already registered')) return '이미 가입한 이메일이에요';
    if (m.contains('password')) return '비밀번호는 6자 이상이어야 해요';
    if (m.contains('email')) return '이메일 형식이 맞지 않아요';
    return e.message;
  }
  if (e is PostgrestException) {
    if (e.code == 'PGRST205' || e.code == '42P01') {
      return 'DB 테이블이 없어요. supabase/schema.sql 을 먼저 실행해 주세요.';
    }
    return e.message;
  }
  return '연결에 실패했어요. 인터넷 연결을 확인해 주세요.';
}
