import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'backend.dart';

/// 문의 글을 AI(OpenAI)로 정리한다.
///
/// 연결 방법 두 가지 (둘 다 없으면 null → 앱이 기본 문구를 쓴다):
///  1. 서버 함수 (권장): Supabase Edge Function `ai-inquiry` 에
///     OPENAI_API_KEY 비밀값을 넣어 두면 앱은 그 함수만 부른다. 키가 앱에 들어가지 않는다.
///  2. 바로 연결 (내 폰 시연용): api_keys.json 에 OPENAI_API_KEY 를 넣으면
///     앱이 OpenAI를 직접 부른다. 키가 APK 안에 들어가므로 APK를 남에게 주면 안 된다.
class Ai {
  static const _key = String.fromEnvironment('OPENAI_API_KEY');
  static const model = String.fromEnvironment(
    'OPENAI_MODEL',
    defaultValue: 'gpt-4o-mini',
  );

  /// AI를 부를 수 있는 설정이 있는지 (키 또는 서버)
  static bool get enabled => _key.isNotEmpty || Backend.configured;

  /// 서버 함수와 같은 지시문
  static const system =
      '너는 청소년 숙소 예약 앱 StayCheck의 문의 글 작성 도우미야. '
      '학생이 고른 질문과 직접 적은 내용을 숙소 담당자에게 보낼 문의 글 하나로 정리해. '
      '규칙: 정중한 존댓말, 4~6문장. 인사 → 숙박 정보(날짜, 학교급, 인원, 보호자 동행 여부, 객실) → '
      '질문을 빠짐없이 하나씩 → 감사 인사 순서. 직접 적은 내용은 뜻을 바꾸지 말고 자연스럽게 다듬어. '
      '주어지지 않은 사실은 지어내지 말고, 이름·전화번호 같은 개인정보는 넣지 마. '
      '제목이나 따옴표 없이 본문만 써.';

  static String prompt(Map<String, Object?> r) {
    final qs = (r['questions'] as List).cast<String>();
    final note = '${r['note'] ?? ''}'.trim();
    return [
      '숙소: ${r['stay']}',
      '객실: ${r['room']}',
      '날짜: ${r['date']} (${r['nights']}박)',
      '학교급: ${r['level']}, 인원: ${r['people']}명, 보호자 동행: ${r['escort']}',
      '고른 질문: ${qs.isEmpty ? '없음' : qs.join(' / ')}',
      '직접 적은 내용: ${note.isEmpty ? '없음' : note}',
    ].join('\n');
  }

  /// 정리된 문의 글. 실패하면 null.
  static Future<String?> inquiry(Map<String, Object?> req) async {
    try {
      final t = _key.isNotEmpty ? await _direct(req) : await _server(req);
      final s = t?.trim();
      return (s == null || s.isEmpty) ? null : s;
    } catch (_) {
      return null;
    }
  }

  static Future<String?> _server(Map<String, Object?> req) async {
    if (!Backend.configured) return null;
    final res = await Supabase.instance.client.functions
        .invoke('ai-inquiry', body: req)
        .timeout(const Duration(seconds: 25));
    final d = res.data;
    return d is Map ? d['text'] as String? : null;
  }

  static Future<String?> _direct(Map<String, Object?> req) async {
    final res = await http
        .post(
          Uri.parse('https://api.openai.com/v1/chat/completions'),
          headers: {
            'Authorization': 'Bearer $_key',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'model': model,
            'messages': [
              {'role': 'system', 'content': system},
              {'role': 'user', 'content': prompt(req)},
            ],
            'max_completion_tokens': 600,
          }),
        )
        .timeout(const Duration(seconds: 25));
    if (res.statusCode != 200) return null;
    final j = jsonDecode(utf8.decode(res.bodyBytes)) as Map;
    return j['choices']?[0]?['message']?['content'] as String?;
  }
}
