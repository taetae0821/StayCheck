-- 시연 계정 역할 지정 (SQL Editor 에서 Run). 여러 번 실행해도 된다.
-- 계정은 앱 회원가입으로 이미 만들어져 있어야 한다 (비밀번호 stay1234).

update public.profiles set role = 'admin', stay_name = null where email = 'admin@stay.check';

update public.profiles set role = 'operator', stay_name = '경포비치호텔' where email = 'gyeongpo@mail.com';
update public.profiles set role = 'operator', stay_name = '호텔야자 강릉역점' where email = 'yaja@mail.com';
update public.profiles set role = 'operator', stay_name = '씨마크호텔' where email = 'op1@stay.check';
update public.profiles set role = 'operator', stay_name = '강릉관광호텔' where email = 'op2@stay.check';
update public.profiles set role = 'operator', stay_name = '호텔주노' where email = 'op3@stay.check';
update public.profiles set role = 'operator', stay_name = '썬옥(SUNOK)' where email = 'op4@stay.check';
update public.profiles set role = 'operator', stay_name = '강릉솔게스트하우스' where email = 'op5@stay.check';
update public.profiles set role = 'operator', stay_name = '아미카사펜션' where email = 'op6@stay.check';
update public.profiles set role = 'operator', stay_name = '산타비치펜션' where email = 'op7@stay.check';
update public.profiles set role = 'operator', stay_name = '크레도펜션' where email = 'op8@stay.check';
update public.profiles set role = 'operator', stay_name = '더강문풀빌라' where email = 'op9@stay.check';
update public.profiles set role = 'operator', stay_name = '그린피스모텔' where email = 'op10@stay.check';

-- 확인
select email, name, role, stay_name from public.profiles order by role, email;
