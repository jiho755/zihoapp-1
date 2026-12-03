-- AI 해설 신고 (Google Play 생성형 AI 정책: 앱 안에서 불쾌하거나 틀린 AI 결과를 신고할 수 있어야 함)
-- Supabase 대시보드 → SQL Editor 에서 한 번 실행하세요. 여러 번 실행해도 안전합니다.
-- (03_email_verification.sql 의 _session_ok() 가 먼저 있어야 합니다.)
-- 신고 내용은 대시보드 Table Editor 의 ai_reports 에서 확인합니다. 계정을 삭제하면 그 계정의 신고도 함께 지워집니다.

create table if not exists public.ai_reports (
  id         bigint generated always as identity primary key,
  user_id    uuid not null references auth.users(id) on delete cascade,
  kind       text not null default 'explain',
  ref        text,                    -- 해설 대상 (예: 창세기 1:1)
  body       text,                    -- 신고 당시 AI 해설 본문
  reason     text not null check (reason in ('offensive','wrong','other')),
  note       text,                    -- 사용자가 덧붙인 말 (선택)
  created_at timestamptz not null default now()
);
create index if not exists ai_reports_user_time on public.ai_reports (user_id, created_at);
alter table public.ai_reports enable row level security;   -- 정책 없음: 아래 함수로만 씀, 앱에서는 읽을 수 없음
revoke all on table public.ai_reports from public, anon, authenticated;

create or replace function public.report_ai(p_kind text, p_ref text, p_body text, p_reason text, p_note text)
returns void
language plpgsql security definer set search_path = ''
as $$
begin
  if auth.uid() is null or not public._session_ok() then raise exception 'not signed in'; end if;
  if p_reason is null or p_reason not in ('offensive','wrong','other') then raise exception 'bad reason'; end if;
  -- 하루 20건까지 (도배 방지)
  if (select count(*) from public.ai_reports
      where user_id = auth.uid() and created_at > now() - interval '1 day') >= 20 then
    raise exception 'too many reports';
  end if;
  insert into public.ai_reports(user_id, kind, ref, body, reason, note)
  values (auth.uid(),
          left(coalesce(nullif(p_kind,''),'explain'), 20),
          left(p_ref, 200),
          left(p_body, 8000),
          p_reason,
          nullif(left(btrim(coalesce(p_note,'')), 500), ''));
end;
$$;

revoke execute on function public.report_ai(text,text,text,text,text) from public, anon;
grant  execute on function public.report_ai(text,text,text,text,text) to authenticated;
