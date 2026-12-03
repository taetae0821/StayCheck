-- StayCheck Supabase 스키마
-- Supabase 대시보드 → SQL Editor → New query 에 전체를 붙여 넣고 Run.
-- 여러 번 실행해도 되도록 작성했다.

-- ───────────────── 계정 (profiles) ─────────────────
-- auth.users 에 가입하면 트리거가 profiles 행을 만든다. 역할 기본값은 'user'(회원).
create table if not exists public.profiles (
  id uuid primary key references auth.users on delete cascade,
  email text not null,
  name text not null default '',
  role text not null default 'user' check (role in ('user', 'operator', 'admin')),
  stay_name text,             -- 운영자가 맡은 숙소 (공공데이터 사업장명)
  created_at timestamptz not null default now()
);
alter table public.profiles enable row level security;

create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles where id = auth.uid() and role = 'admin');
$$;

-- 로그인한 운영자의 숙소 이름 (운영자가 아니면 null)
create or replace function public.my_stay() returns text
language sql stable security definer set search_path = public as $$
  select stay_name from profiles where id = auth.uid() and role = 'operator';
$$;

-- 운영자인지
create or replace function public.is_operator() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles where id = auth.uid() and role = 'operator');
$$;

create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into profiles (id, email, name)
  values (new.id, new.email, coalesce(new.raw_user_meta_data ->> 'name', ''))
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- 트리거를 만들기 전에 가입한 계정도 profiles 행을 만들어 준다 (이미 있으면 건너뜀).
insert into public.profiles (id, email, name)
select id, email, coalesce(raw_user_meta_data ->> 'name', '')
from auth.users
on conflict (id) do nothing;

drop policy if exists "profiles: 본인 또는 관리자 조회" on public.profiles;
create policy "profiles: 본인 또는 관리자 조회" on public.profiles
  for select using (id = auth.uid() or public.is_admin());

drop policy if exists "profiles: 본인 이름 수정" on public.profiles;
create policy "profiles: 본인 이름 수정" on public.profiles
  for update using (id = auth.uid());

-- 역할·담당 숙소는 아래 관리자 함수로만 바꾼다 (본인이 role 을 못 올리게).
revoke update on public.profiles from authenticated, anon;
grant update (name) on public.profiles to authenticated;

-- 관리자: 가입된 계정을 운영자로 지정
create or replace function public.set_operator(p_email text, p_name text, p_stay text)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception '관리자만 할 수 있어요'; end if;
  update profiles set role = 'operator', name = p_name, stay_name = nullif(trim(p_stay), '')
   where email = lower(trim(p_email)) and role <> 'admin';
  if not found then raise exception '해당 이메일 계정이 없어요'; end if;
end;
$$;

-- 관리자: 운영자 해제 (계정은 일반 회원으로 남는다)
create or replace function public.remove_operator(p_id uuid)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception '관리자만 할 수 있어요'; end if;
  update profiles set role = 'user', stay_name = null
   where id = p_id and role = 'operator';
end;
$$;

-- ───────────────── 찜 (favorites) ─────────────────
create table if not exists public.favorites (
  user_id uuid not null default auth.uid() references public.profiles on delete cascade,
  stay_id text not null,
  created_at timestamptz not null default now(),
  primary key (user_id, stay_id)
);
alter table public.favorites enable row level security;

drop policy if exists "favorites: 본인만" on public.favorites;
create policy "favorites: 본인만" on public.favorites
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());

-- ───────────────── 숙소 청소년 정책 (stay_policies) ─────────────────
create table if not exists public.stay_policies (
  stay_name text primary key,
  data jsonb not null,
  updated_by uuid default auth.uid() references public.profiles on delete set null,
  updated_at timestamptz not null default now()
);
alter table public.stay_policies enable row level security;

drop policy if exists "stay_policies: 누구나 조회" on public.stay_policies;
create policy "stay_policies: 누구나 조회" on public.stay_policies
  for select using (true);

drop policy if exists "stay_policies: 담당 운영자·관리자 저장" on public.stay_policies;
create policy "stay_policies: 담당 운영자·관리자 저장" on public.stay_policies
  for all using (public.is_admin() or stay_name = public.my_stay())
  with check (public.is_admin() or stay_name = public.my_stay());

-- ───────────────── 문의 (inquiries) ─────────────────
create table if not exists public.inquiries (
  id bigint generated always as identity primary key,
  user_id uuid not null default auth.uid() references public.profiles on delete cascade,
  stay_id text not null,
  stay_name text not null,
  room text not null default '',
  body text not null,
  ai boolean not null default false,
  edited boolean not null default false,
  answered boolean not null default false,
  reply text not null default '',
  created_at timestamptz not null default now()
);
alter table public.inquiries enable row level security;

drop policy if exists "inquiries: 작성자·담당 운영자·관리자 조회" on public.inquiries;
create policy "inquiries: 작성자·담당 운영자·관리자 조회" on public.inquiries
  for select using (
    user_id = auth.uid() or stay_name = public.my_stay() or public.is_admin()
  );

drop policy if exists "inquiries: 본인 작성" on public.inquiries;
create policy "inquiries: 본인 작성" on public.inquiries
  for insert with check (user_id = auth.uid());

drop policy if exists "inquiries: 담당 운영자·관리자 답변" on public.inquiries;
create policy "inquiries: 담당 운영자·관리자 답변" on public.inquiries
  for update using (stay_name = public.my_stay() or public.is_admin());

-- ───────────────── 운영자가 추가하는 숙소 (stays) ─────────────────
-- 공공데이터(CSV·관광공사)에 없는 숙소를 앱에서 등록할 때 쓴다.
create table if not exists public.stays (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  kind text not null default '숙박',
  address text not null default '',
  tel text not null default '',
  rooms int not null default 0,
  created_by uuid default auth.uid() references public.profiles on delete set null,
  created_at timestamptz not null default now()
);
alter table public.stays enable row level security;

-- 등록 요청 → 관리자 승인 흐름
alter table public.stays add column if not exists status text not null default 'pending'
  check (status in ('pending', 'approved', 'rejected'));
alter table public.stays add column if not exists claim text;          -- 공공데이터에 이미 있는 숙소면 그 이름
alter table public.stays add column if not exists reject_reason text;
alter table public.stays add column if not exists reviewed_at timestamptz;

-- 이 숙소를 내가 맡았는지: 관리자가 맡긴 숙소이거나 내가 등록한 숙소
create or replace function public.owns_stay(p_name text) returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce(p_name = public.my_stay(), false)
      or exists (
        select 1 from stays
        where created_by = auth.uid() and status = 'approved'
          and coalesce(claim, name) = p_name
      );
$$;

drop policy if exists "stays: 누구나 조회" on public.stays;
create policy "stays: 누구나 조회" on public.stays for select using (
  status = 'approved' or created_by = auth.uid() or public.is_admin()
);

drop policy if exists "stays: 운영자·관리자 등록" on public.stays;
create policy "stays: 운영자·관리자 등록" on public.stays
  for insert with check (
    (public.is_admin() or public.is_operator())
    and status = 'pending' and created_by = auth.uid()
  );
  
-- 승인·반려는 관리자만
drop policy if exists "stays: 등록자·관리자 수정" on public.stays;
drop policy if exists "stays: 관리자 승인" on public.stays;
create policy "stays: 관리자 승인" on public.stays
  for update using (public.is_admin()) with check (public.is_admin());

drop policy if exists "stays: 관리자 삭제" on public.stays;
create policy "stays: 관리자 삭제" on public.stays
  for delete using (public.is_admin());

-- ───────────────── 내가 등록한 숙소도 정책·문의를 다룰 수 있게 ─────────────────
-- (owns_stay 는 stays 테이블이 있어야 만들 수 있어서 여기서 정책을 다시 만든다)
drop policy if exists "stay_policies: 담당 운영자·관리자 저장" on public.stay_policies;
create policy "stay_policies: 담당 운영자·관리자 저장" on public.stay_policies
  for all using (public.is_admin() or public.owns_stay(stay_name))
  with check (public.is_admin() or public.owns_stay(stay_name));

drop policy if exists "inquiries: 작성자·담당 운영자·관리자 조회" on public.inquiries;
create policy "inquiries: 작성자·담당 운영자·관리자 조회" on public.inquiries
  for select using (
    user_id = auth.uid() or public.owns_stay(stay_name) or public.is_admin()
  );

drop policy if exists "inquiries: 담당 운영자·관리자 답변" on public.inquiries;
create policy "inquiries: 담당 운영자·관리자 답변" on public.inquiries
  for update using (public.owns_stay(stay_name) or public.is_admin());

-- ───────────────── 운영자가 연결된 숙소 (앱 예약 가능) ─────────────────
-- 학생 앱이 '이 숙소는 앱으로 예약할 수 없습니다'를 판단할 때 쓴다.
-- profiles 는 본인·관리자만 볼 수 있어서, 숙소 이름만 돌려주는 함수로 공개한다.
create or replace function public.operated_stays() returns setof text
language sql stable security definer set search_path = public as $$
  select stay_name from profiles where role = 'operator' and stay_name is not null
  union
  select coalesce(claim, name) from stays where status = 'approved';
$$;
grant execute on function public.operated_stays() to anon, authenticated;

-- ───────────────── 예약 (reservations) ─────────────────
-- 보호자 동의 → 운영자 승인 → 결제가 끝나면 학생 앱이 만든다.
create table if not exists public.reservations (
  id bigint generated always as identity primary key,
  user_id uuid not null default auth.uid() references public.profiles on delete cascade,
  stay_id text not null,
  stay_name text not null,
  room text not null default '',
  check_in date not null,
  nights int not null default 1 check (nights >= 1),
  guests text[] not null default '{}',   -- 투숙객 이름 (첫 번째가 예약한 학생)
  price int not null default 0,
  created_at timestamptz not null default now()
);
alter table public.reservations enable row level security;

drop policy if exists "reservations: 예약자·담당 운영자·관리자 조회" on public.reservations;
create policy "reservations: 예약자·담당 운영자·관리자 조회" on public.reservations
  for select using (
    user_id = auth.uid() or public.owns_stay(stay_name) or public.is_admin()
  );

drop policy if exists "reservations: 본인 예약" on public.reservations;
create policy "reservations: 본인 예약" on public.reservations
  for insert with check (user_id = auth.uid());

-- ───────────────── 첫 관리자 지정 ─────────────────
-- 앱에서 관리자로 쓸 이메일로 먼저 회원가입한 뒤, 아래 줄의 이메일을 바꿔 실행:
-- update public.profiles set role = 'admin' where email = '관리자이메일@example.com';
