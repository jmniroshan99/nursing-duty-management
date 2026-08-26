create extension if not exists "uuid-ossp";
create type public.app_role as enum ('admin','sister','doctor','nurse');
create type public.shift_type as enum ('morning','evening','night');
create type public.roster_status as enum ('draft','review','approved','published');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  role public.app_role not null default 'nurse',
  phone text,
  active boolean not null default true,
  created_at timestamptz not null default now()
);
create table public.wards (
  id uuid primary key default uuid_generate_v4(),
  name text not null unique,
  code text not null unique,
  minimum_nurses integer not null default 1 check (minimum_nurses > 0),
  created_at timestamptz not null default now()
);
create table public.nurses (
  id uuid primary key default uuid_generate_v4(),
  profile_id uuid unique references public.profiles(id) on delete cascade,
  employee_no text not null unique,
  ward_id uuid references public.wards(id),
  grade text not null default 'RN',
  skills text[] not null default '{}',
  max_weekly_hours integer not null default 40,
  max_consecutive_nights integer not null default 2
);
create table public.leave_requests (
  id uuid primary key default uuid_generate_v4(),
  nurse_id uuid not null references public.nurses(id) on delete cascade,
  start_date date not null,
  end_date date not null,
  reason text,
  status text not null default 'pending' check(status in ('pending','approved','rejected')),
  created_at timestamptz not null default now(),
  check(end_date >= start_date)
);
create table public.rosters (
  id uuid primary key default uuid_generate_v4(),
  ward_id uuid references public.wards(id),
  month date not null,
  status public.roster_status not null default 'draft',
  fairness_score numeric(5,2),
  created_by uuid references public.profiles(id),
  approved_by uuid references public.profiles(id),
  published_at timestamptz,
  created_at timestamptz not null default now(),
  unique(ward_id, month)
);
create table public.shift_assignments (
  id uuid primary key default uuid_generate_v4(),
  roster_id uuid not null references public.rosters(id) on delete cascade,
  nurse_id uuid not null references public.nurses(id),
  ward_id uuid not null references public.wards(id),
  duty_date date not null,
  shift public.shift_type not null,
  locked boolean not null default false,
  notes text,
  unique(nurse_id, duty_date, shift)
);
create table public.attendance (
  id uuid primary key default uuid_generate_v4(),
  assignment_id uuid not null unique references public.shift_assignments(id) on delete cascade,
  check_in timestamptz,
  check_out timestamptz,
  status text not null default 'scheduled' check(status in ('scheduled','present','late','absent')),
  approved_by uuid references public.profiles(id)
);
create table public.audit_logs (
  id bigint generated always as identity primary key,
  actor_id uuid references public.profiles(id),
  action text not null,
  entity text not null,
  entity_id text,
  metadata jsonb not null default '{}',
  created_at timestamptz not null default now()
);

create or replace function public.current_role() returns public.app_role language sql stable security definer set search_path=public as $$
  select role from public.profiles where id = auth.uid()
$$;

alter table public.profiles enable row level security;
alter table public.wards enable row level security;
alter table public.nurses enable row level security;
alter table public.leave_requests enable row level security;
alter table public.rosters enable row level security;
alter table public.shift_assignments enable row level security;
alter table public.attendance enable row level security;
alter table public.audit_logs enable row level security;

create policy "profiles self or managers" on public.profiles for select using (id=auth.uid() or public.current_role() in ('admin','sister'));
create policy "wards authenticated read" on public.wards for select to authenticated using (true);
create policy "nurses authenticated read" on public.nurses for select to authenticated using (true);
create policy "leave owner or managers read" on public.leave_requests for select using (nurse_id in (select id from public.nurses where profile_id=auth.uid()) or public.current_role() in ('admin','sister'));
create policy "leave owner creates" on public.leave_requests for insert with check (nurse_id in (select id from public.nurses where profile_id=auth.uid()));
create policy "rosters authenticated read" on public.rosters for select to authenticated using (true);
create policy "assignments authenticated read" on public.shift_assignments for select to authenticated using (true);
create policy "managers manage rosters" on public.rosters for all using (public.current_role() in ('admin','sister')) with check (public.current_role() in ('admin','sister'));
create policy "managers manage assignments" on public.shift_assignments for all using (public.current_role() in ('admin','sister')) with check (public.current_role() in ('admin','sister'));
create policy "attendance authenticated read" on public.attendance for select to authenticated using (true);
create policy "managers manage attendance" on public.attendance for all using (public.current_role() in ('admin','sister')) with check (public.current_role() in ('admin','sister'));
create policy "admins read audit" on public.audit_logs for select using (public.current_role()='admin');

insert into public.wards(id,name,code,minimum_nurses) values
('20000000-0000-0000-0000-000000000003','Emergency Unit','ER',6),
('20000000-0000-0000-0000-000000000001','Intensive Care Unit','ICU',4),
('20000000-0000-0000-0000-000000000002','Medical Ward','MED',5),
('20000000-0000-0000-0000-000000000008','Surgical Ward','SUR',4),
('20000000-0000-0000-0000-000000000009','Pediatric Ward','PED',3)
on conflict do nothing;
