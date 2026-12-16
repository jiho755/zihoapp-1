-- 닉네임 계정용 기능 정리 (구글·카카오 로그인으로 전환 후)
-- 이메일 인증, 인증번호 메일 발송(Resend), 복구코드, 비밀번호 재설정에 쓰던 함수·테이블·비밀값을 지웁니다.
-- Supabase 대시보드 → SQL Editor 에 전체를 붙여 넣고 Run 하세요. 여러 번 실행해도 안전합니다.
-- ※ 되돌릴 수 없습니다. 이 테이블들의 데이터(이메일 등록, 인증번호, 복구코드 기록)는 영구 삭제됩니다.
-- ※ 계속 쓰는 것(지우지 않음): _session_ok, revoke_other_sessions, session_alive, delete_my_account,
--   get/set_verse_hide, get/set_tour_done, ai_consume, ai_refund, report_ai, profiles, entries, user_prefs, ai_* 테이블

begin;

-- 1) 앱에서 부르던 함수
drop function if exists public.my_email();
drop function if exists public.request_email_registration(text);
drop function if exists public.confirm_email_registration(text, text);
drop function if exists public.request_code_reissue(text);
drop function if exists public.reissue_code_with_email(text, text, text);
drop function if exists public.reset_password_with_code(text, text, text);
drop function if exists public.set_recovery_code(text);

-- 2) 내부 도우미 함수
drop function if exists public._send_code_mail(text, text, text);
drop function if exists public._issue_code(uuid, text, text);
drop function if exists public._check_code(uuid, text, text, text);
drop function if exists public._new_code();
drop function if exists public._code_hash(uuid, text);
drop function if exists public._mask_email(text);

-- 3) 테이블
drop table if exists public.email_codes;
drop table if exists public.account_emails;
drop table if exists public.recovery_codes;

-- 4) 메일 발송(Resend) 비밀값
delete from vault.secrets where name in ('resend_api_key', 'mail_from');

commit;

-- 5) (선택) 남아 있는 닉네임 계정 삭제
--    새 앱에서는 닉네임으로 로그인할 수 없어서 더 쓸 수 없는 계정입니다.
--    지우려면 아래 두 줄의 맨 앞 "--" 를 지우고 이 부분만 다시 실행하세요. 계정의 기록·설정도 함께 지워집니다.
-- delete from auth.users
--  where coalesce(raw_app_meta_data->>'provider', 'email') = 'email';

-- 확인: 아래 결과가 비어 있으면 정리가 끝난 거예요.
select p.proname
  from pg_proc p join pg_namespace n on n.oid = p.pronamespace
 where n.nspname = 'public'
   and p.proname in ('my_email','request_email_registration','confirm_email_registration','request_code_reissue',
                     'reissue_code_with_email','reset_password_with_code','set_recovery_code','_send_code_mail',
                     '_issue_code','_check_code','_new_code','_code_hash','_mask_email');
