// StayCheck 문의 글 AI 정리 (Supabase Edge Function)
//
// 키는 앱이 아니라 여기(서버)에만 둔다:
//   Supabase 대시보드 → Edge Functions → Secrets 에 OPENAI_API_KEY 추가
//   (선택) OPENAI_MODEL 로 모델 변경, 기본 gpt-4o-mini
// 배포: 대시보드 → Edge Functions → Deploy a new function → 이름 ai-inquiry → 이 파일 내용 붙여 넣기
//   또는 CLI: npx supabase functions deploy ai-inquiry

const SYSTEM =
  "너는 청소년 숙소 예약 앱 StayCheck의 문의 글 작성 도우미야. " +
  "학생이 고른 질문과 직접 적은 내용을 숙소 담당자에게 보낼 문의 글 하나로 정리해. " +
  "규칙: 정중한 존댓말, 4~6문장. 인사 → 숙박 정보(날짜, 학교급, 인원, 보호자 동행 여부, 객실) → " +
  "질문을 빠짐없이 하나씩 → 감사 인사 순서. 직접 적은 내용은 뜻을 바꾸지 말고 자연스럽게 다듬어. " +
  "주어지지 않은 사실은 지어내지 말고, 이름·전화번호 같은 개인정보는 넣지 마. " +
  "제목이나 따옴표 없이 본문만 써.";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

const s = (v: unknown, max = 300) => String(v ?? "").slice(0, max);

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  const key = Deno.env.get("OPENAI_API_KEY");
  if (!key) return Response.json({ error: "no key" }, { status: 500, headers: cors });

  const r = await req.json().catch(() => ({}));
  const qs: string[] = Array.isArray(r.questions) ? r.questions.slice(0, 6).map((q: unknown) => s(q, 100)) : [];
  const note = s(r.note, 800).trim();
  const user = [
    `숙소: ${s(r.stay, 80)}`,
    `객실: ${s(r.room, 80)}`,
    `날짜: ${s(r.date, 40)} (${s(r.nights, 3)}박)`,
    `학교급: ${s(r.level, 10)}, 인원: ${s(r.people, 3)}명, 보호자 동행: ${s(r.escort, 10)}`,
    `고른 질문: ${qs.length ? qs.join(" / ") : "없음"}`,
    `직접 적은 내용: ${note || "없음"}`,
  ].join("\n");

  const res = await fetch("https://api.openai.com/v1/chat/completions", {
    method: "POST",
    headers: { Authorization: `Bearer ${key}`, "Content-Type": "application/json" },
    body: JSON.stringify({
      model: Deno.env.get("OPENAI_MODEL") ?? "gpt-4o-mini",
      messages: [
        { role: "system", content: SYSTEM },
        { role: "user", content: user },
      ],
      max_completion_tokens: 600,
    }),
  });
  if (!res.ok) return Response.json({ error: `openai ${res.status}` }, { status: 502, headers: cors });
  const j = await res.json();
  return Response.json({ text: j.choices?.[0]?.message?.content ?? "" }, { headers: cors });
});
