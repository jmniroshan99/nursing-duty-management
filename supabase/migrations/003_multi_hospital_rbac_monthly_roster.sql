-- NurseFlow multi-hospital RBAC and monthly roster workflow.
-- Apply after 001_initial_schema.sql and 002_roster_engine.sql.

create table if not exists public.hospitals (
  id uuid primary key default uuid_generate_v4(),
  name text not null unique,
  code text not null unique,
  hospital_type text not null default 'government',
  district text not null,
  administrator_name text not null,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

insert into public.hospitals(id,name,code,hospital_type,district,administrator_name) values
('10000000-0000-0000-0000-000000000001','Colombo General Hospital','CGH','government','Colombo','Amara Silva'),
('10000000-0000-0000-0000-000000000002','Kandy Teaching Hospital','KTH','government','Kandy','Ruwan Jayasinghe'),
('10000000-0000-0000-0000-000000000003','Galle District Hospital','GDH','government','Galle','Hiruni De Silva')
on conflict (id) do update set name=excluded.name, code=excluded.code, administrator_name=excluded.administrator_name;

alter table public.profiles add column if not exists hospital_id uuid references public.hospitals(id);
alter table public.profiles add column if not exists primary_ward_id uuid;
alter table public.wards add column if not exists hospital_id uuid references public.hospitals(id);
alter table public.wards add column if not exists sister_name text;
alter table public.wards add column if not exists active boolean not null default true;
alter table public.nurses add column if not exists hospital_id uuid references public.hospitals(id);
alter table public.nurses add column if not exists active boolean not null default true;
alter table public.nurses add column if not exists max_monthly_hours integer not null default 180 check(max_monthly_hours between 48 and 240);
alter table public.nurses add column if not exists max_consecutive_days integer not null default 6 check(max_consecutive_days between 1 and 10);
alter table public.nurses add column if not exists medical_restrictions text[] not null default '{}';

update public.wards set hospital_id='10000000-0000-0000-0000-000000000001' where hospital_id is null;
update public.wards set sister_name=case name
  when 'Intensive Care Unit' then 'Nimali Perera' when 'Medical Ward' then 'Sajini Fernando'
  when 'Emergency Unit' then 'Fathima Rizvi' when 'Surgical Ward' then 'Anushka Madushani'
  when 'Pediatric Ward' then 'Thilini Karunaratne' else coalesce(sister_name,'Assigned Ward Sister') end
where sister_name is null;
update public.nurses n set hospital_id=w.hospital_id from public.wards w where n.ward_id=w.id and n.hospital_id is null;
update public.profiles p set hospital_id=n.hospital_id,primary_ward_id=n.ward_id from public.nurses n where n.profile_id=p.id and p.hospital_id is null;
alter table public.wards alter column hospital_id set not null;

alter table public.wards drop constraint if exists wards_name_key;
alter table public.wards drop constraint if exists wards_code_key;
create unique index if not exists wards_hospital_name_unique on public.wards(hospital_id,name);
create unique index if not exists wards_hospital_code_unique on public.wards(hospital_id,code);
create unique index if not exists one_named_sister_per_hospital on public.wards(hospital_id,sister_name);
alter table public.wards alter column sister_name set not null;
create unique index if not exists one_active_sister_per_ward on public.profiles(primary_ward_id) where role='sister' and active;
alter table public.profiles drop constraint if exists profiles_primary_ward_id_fkey;
alter table public.profiles add constraint profiles_primary_ward_id_fkey foreign key(primary_ward_id) references public.wards(id);

insert into public.wards(id,hospital_id,name,code,minimum_nurses,sister_name) values
('20000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000001','Intensive Care Unit','CGH-ICU',3,'Nimali Perera'),
('20000000-0000-0000-0000-000000000002','10000000-0000-0000-0000-000000000001','Medical Ward','CGH-MED',3,'Sajini Fernando'),
('20000000-0000-0000-0000-000000000003','10000000-0000-0000-0000-000000000001','Emergency Unit','CGH-ER',3,'Fathima Rizvi'),
('20000000-0000-0000-0000-000000000004','10000000-0000-0000-0000-000000000002','Surgical Ward','KTH-SUR',3,'Ishara Kumari'),
('20000000-0000-0000-0000-000000000005','10000000-0000-0000-0000-000000000002','Pediatric Ward','KTH-PED',3,'Dilani Wijesinghe'),
('20000000-0000-0000-0000-000000000006','10000000-0000-0000-0000-000000000003','Medical Ward','GDH-MED',3,'Nadeesha Gamage'),
('20000000-0000-0000-0000-000000000007','10000000-0000-0000-0000-000000000003','Maternity Ward','GDH-MAT',3,'Shalini Dias')
on conflict (hospital_id,name) do update set sister_name=excluded.sister_name,code=excluded.code;

-- Ten workforce records per ward. Auth profiles can be linked during staff onboarding.
insert into public.nurses(employee_no,ward_id,hospital_id,grade,skills,max_weekly_hours,max_consecutive_nights,max_monthly_hours,max_consecutive_days)
select w.code||'-N'||lpad(series.n::text,2,'0'),w.id,w.hospital_id,
  case when series.n<=2 then 'Senior RN' else 'RN' end,
  array['General',case when w.name='Intensive Care Unit' then 'ICU' when w.name='Emergency Unit' then 'Emergency' when w.name='Surgical Ward' then 'Surgical' when w.name='Pediatric Ward' then 'Pediatric' when w.name='Maternity Ward' then 'Maternity' else 'Medical' end],
  40,2,180,6
from public.wards w cross join generate_series(1,10) as series(n)
where w.hospital_id in ('10000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000002','10000000-0000-0000-0000-000000000003')
on conflict (employee_no) do nothing;

create table if not exists public.hospital_users (
  hospital_id uuid not null references public.hospitals(id) on delete cascade,
  profile_id uuid not null references public.profiles(id) on delete cascade,
  role public.app_role not null,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  primary key(hospital_id,profile_id)
);

create table if not exists public.shift_types (
  id uuid primary key default uuid_generate_v4(), hospital_id uuid references public.hospitals(id) on delete cascade,
  name public.shift_type not null, start_time time not null, end_time time not null, duration_hours numeric(4,1) not null,
  unique(hospital_id,name)
);
insert into public.shift_types(hospital_id,name,start_time,end_time,duration_hours)
select h.id,s.name,s.start_time,s.end_time,s.hours from public.hospitals h cross join (values
('morning'::public.shift_type,'07:00'::time,'13:00'::time,6),('evening'::public.shift_type,'13:00'::time,'19:00'::time,6),('night'::public.shift_type,'19:00'::time,'07:00'::time,12)
) as s(name,start_time,end_time,hours) on conflict do nothing;

create table if not exists public.roster_rules (
  id uuid primary key default uuid_generate_v4(), hospital_id uuid not null references public.hospitals(id) on delete cascade,
  ward_id uuid references public.wards(id) on delete cascade, max_monthly_hours integer not null default 180,
  minimum_rest_hours integer not null default 10, max_consecutive_days integer not null default 6,
  max_night_duties integer not null default 8, required_per_shift integer not null default 1 check(required_per_shift between 1 and 10),
  public_holiday_rules jsonb not null default '{}', updated_at timestamptz not null default now()
);

alter table public.rosters add column if not exists hospital_id uuid references public.hospitals(id);
alter table public.rosters add column if not exists validation_issues jsonb not null default '[]';
alter table public.rosters add column if not exists coverage_percentage numeric(5,2);
alter table public.rosters add column if not exists locked_at timestamptz;
alter table public.rosters add column if not exists archived_at timestamptz;
alter table public.audit_logs add column if not exists hospital_id uuid references public.hospitals(id);
alter table public.audit_logs add column if not exists ward_id uuid references public.wards(id);
alter table public.audit_logs add column if not exists actor_role text;
alter table public.audit_logs add column if not exists previous_value jsonb;
alter table public.audit_logs add column if not exists new_value jsonb;
alter table public.audit_logs add column if not exists reason text;
update public.rosters r set hospital_id=w.hospital_id from public.wards w where r.ward_id=w.id and r.hospital_id is null;
create index if not exists rosters_hospital_month_idx on public.rosters(hospital_id,month,status);
create index if not exists assignments_nurse_date_idx on public.shift_assignments(nurse_id,duty_date);

create table if not exists public.shift_swap_requests (
  id uuid primary key default uuid_generate_v4(), requester_nurse_id uuid not null references public.nurses(id),
  target_nurse_id uuid references public.nurses(id), assignment_id uuid not null references public.shift_assignments(id),
  reason text, status text not null default 'pending' check(status in ('pending','accepted','rejected','approved','cancelled')),
  reviewed_by uuid references public.profiles(id), created_at timestamptz not null default now()
);
create table if not exists public.roster_approvals (
  id uuid primary key default uuid_generate_v4(), roster_id uuid not null references public.rosters(id) on delete cascade,
  stage text not null check(stage in ('sister_review','admin_review','approved','published','reopened','archived')),
  actor_id uuid not null references public.profiles(id), reason text, created_at timestamptz not null default now()
);
create table if not exists public.roster_exports (
  id uuid primary key default uuid_generate_v4(), roster_id uuid not null references public.rosters(id) on delete cascade,
  format text not null check(format in ('pdf','csv')), scope text not null check(scope in ('hospital','ward','nurse')),
  exported_by uuid not null references public.profiles(id), created_at timestamptz not null default now()
);

create or replace function public.enforce_ward_nurse_limit() returns trigger language plpgsql set search_path=public as $$
begin
  if new.active and new.ward_id is not null and (select count(*) from public.nurses where ward_id=new.ward_id and active and id<>new.id) >= 10 then
    raise exception 'A ward may have no more than 10 active nurses';
  end if;
  if new.ward_id is not null and new.hospital_id <> (select hospital_id from public.wards where id=new.ward_id) then
    raise exception 'Nurse hospital and ward hospital must match';
  end if;
  return new;
end $$;
drop trigger if exists nurses_ward_limit on public.nurses;
create trigger nurses_ward_limit before insert or update of ward_id,active,hospital_id on public.nurses for each row execute function public.enforce_ward_nurse_limit();

create or replace function public.audit_roster_change() returns trigger language plpgsql security definer set search_path=public as $$
declare row_data record; hospital uuid; ward uuid;
begin
  row_data:=case when tg_op='DELETE' then old else new end;
  if tg_table_name='rosters' then hospital:=row_data.hospital_id; ward:=row_data.ward_id;
  else ward:=row_data.ward_id; select hospital_id into hospital from public.wards where id=ward; end if;
  insert into public.audit_logs(actor_id,actor_role,hospital_id,ward_id,action,entity,entity_id,previous_value,new_value)
  values(auth.uid(),public.current_role()::text,hospital,ward,lower(tg_op),tg_table_name,row_data.id::text,
    case when tg_op in ('UPDATE','DELETE') then to_jsonb(old) else null end,
    case when tg_op in ('INSERT','UPDATE') then to_jsonb(new) else null end);
  if tg_op='DELETE' then return old; else return new; end if;
end $$;
drop trigger if exists audit_rosters on public.rosters;
create trigger audit_rosters after insert or update or delete on public.rosters for each row execute function public.audit_roster_change();
drop trigger if exists audit_shift_assignments on public.shift_assignments;
create trigger audit_shift_assignments after insert or update or delete on public.shift_assignments for each row execute function public.audit_roster_change();

create or replace function public.current_hospital_id() returns uuid language sql stable security definer set search_path=public as $$ select hospital_id from public.profiles where id=auth.uid() $$;
create or replace function public.current_ward_id() returns uuid language sql stable security definer set search_path=public as $$ select primary_ward_id from public.profiles where id=auth.uid() $$;
create or replace function public.is_system_admin() returns boolean language sql stable security definer set search_path=public as $$ select coalesce((select role in ('super_admin','admin') from public.profiles where id=auth.uid()),false) $$;

alter table public.hospitals enable row level security;
alter table public.hospital_users enable row level security;
alter table public.shift_types enable row level security;
alter table public.roster_rules enable row level security;
alter table public.shift_swap_requests enable row level security;
alter table public.roster_approvals enable row level security;
alter table public.roster_exports enable row level security;

drop policy if exists "wards authenticated read" on public.wards;
drop policy if exists "nurses authenticated read" on public.nurses;
drop policy if exists "rosters authenticated read" on public.rosters;
drop policy if exists "assignments authenticated read" on public.shift_assignments;
drop policy if exists "managers manage rosters" on public.rosters;
drop policy if exists "managers manage assignments" on public.shift_assignments;
drop policy if exists "profiles self or managers" on public.profiles;
drop policy if exists "leave owner or managers read" on public.leave_requests;
drop policy if exists "attendance authenticated read" on public.attendance;
drop policy if exists "managers manage attendance" on public.attendance;
drop policy if exists "admins read audit" on public.audit_logs;

create policy "hospital scoped read" on public.hospitals for select to authenticated using(public.is_system_admin() or id=public.current_hospital_id());
create policy "super admins manage hospitals" on public.hospitals for all to authenticated using(public.is_system_admin()) with check(public.is_system_admin());
create policy "hospital admins update own hospital" on public.hospitals for update to authenticated using(public.current_role()='hospital_admin' and id=public.current_hospital_id()) with check(id=public.current_hospital_id());
create policy "hospital users scoped read" on public.hospital_users for select to authenticated using(public.is_system_admin() or hospital_id=public.current_hospital_id());
create policy "admins manage hospital users" on public.hospital_users for all to authenticated using(public.is_system_admin() or (public.current_role()='hospital_admin' and hospital_id=public.current_hospital_id())) with check(public.is_system_admin() or (public.current_role()='hospital_admin' and hospital_id=public.current_hospital_id()));
create policy "wards hospital scoped" on public.wards for select to authenticated using(public.is_system_admin() or hospital_id=public.current_hospital_id());
create policy "admins manage scoped wards" on public.wards for all to authenticated using(public.is_system_admin() or (public.current_role()='hospital_admin' and hospital_id=public.current_hospital_id())) with check(public.is_system_admin() or (public.current_role()='hospital_admin' and hospital_id=public.current_hospital_id()));
create policy "nurses hospital scoped" on public.nurses for select to authenticated using(public.is_system_admin() or hospital_id=public.current_hospital_id());
create policy "admins manage scoped nurses" on public.nurses for all to authenticated using(public.is_system_admin() or (public.current_role()='hospital_admin' and hospital_id=public.current_hospital_id())) with check(public.is_system_admin() or (public.current_role()='hospital_admin' and hospital_id=public.current_hospital_id()));
create policy "profiles scoped read" on public.profiles for select to authenticated using(id=auth.uid() or public.is_system_admin() or (hospital_id=public.current_hospital_id() and (public.current_role()='hospital_admin' or (public.current_role()='sister' and primary_ward_id=public.current_ward_id()))));
create policy "leave scoped read" on public.leave_requests for select to authenticated using(nurse_id in(select id from public.nurses where profile_id=auth.uid()) or public.is_system_admin() or nurse_id in(select id from public.nurses where hospital_id=public.current_hospital_id() and (public.current_role()='hospital_admin' or ward_id=public.current_ward_id())));
create policy "managers review scoped leave" on public.leave_requests for update to authenticated using(public.is_system_admin() or nurse_id in(select id from public.nurses where hospital_id=public.current_hospital_id() and (public.current_role()='hospital_admin' or (public.current_role()='sister' and ward_id=public.current_ward_id())))) with check(public.is_system_admin() or nurse_id in(select id from public.nurses where hospital_id=public.current_hospital_id() and (public.current_role()='hospital_admin' or (public.current_role()='sister' and ward_id=public.current_ward_id()))));
create policy "rosters hospital scoped" on public.rosters for select to authenticated using(public.is_system_admin() or hospital_id=public.current_hospital_id());
create policy "assignments hospital scoped" on public.shift_assignments for select to authenticated using(public.is_system_admin() or ward_id in(select id from public.wards where hospital_id=public.current_hospital_id()));
create policy "admins manage hospital rosters" on public.rosters for all to authenticated using(public.is_system_admin() or (public.current_role()='hospital_admin' and hospital_id=public.current_hospital_id()) or (public.current_role()='sister' and ward_id=public.current_ward_id() and status in ('draft','generated','sister_review'))) with check(public.is_system_admin() or (public.current_role()='hospital_admin' and hospital_id=public.current_hospital_id()) or (public.current_role()='sister' and ward_id=public.current_ward_id() and status in ('draft','generated','sister_review','admin_review')));
create policy "managers manage scoped assignments" on public.shift_assignments for all to authenticated using(public.is_system_admin() or (public.current_role()='hospital_admin' and ward_id in(select id from public.wards where hospital_id=public.current_hospital_id())) or (public.current_role()='sister' and ward_id=public.current_ward_id() and not locked)) with check(public.is_system_admin() or (public.current_role()='hospital_admin' and ward_id in(select id from public.wards where hospital_id=public.current_hospital_id())) or (public.current_role()='sister' and ward_id=public.current_ward_id() and not locked));
create policy "shift types hospital scoped" on public.shift_types for select to authenticated using(public.is_system_admin() or hospital_id=public.current_hospital_id());
create policy "roster rules hospital scoped" on public.roster_rules for select to authenticated using(public.is_system_admin() or hospital_id=public.current_hospital_id());
create policy "admins manage shift types" on public.shift_types for all to authenticated using(public.is_system_admin() or (public.current_role()='hospital_admin' and hospital_id=public.current_hospital_id())) with check(public.is_system_admin() or (public.current_role()='hospital_admin' and hospital_id=public.current_hospital_id()));
create policy "managers manage roster rules" on public.roster_rules for all to authenticated using(public.is_system_admin() or (hospital_id=public.current_hospital_id() and (public.current_role()='hospital_admin' or (public.current_role()='sister' and ward_id=public.current_ward_id())))) with check(public.is_system_admin() or (hospital_id=public.current_hospital_id() and (public.current_role()='hospital_admin' or (public.current_role()='sister' and ward_id=public.current_ward_id()))));
create policy "approvals hospital scoped" on public.roster_approvals for select to authenticated using(roster_id in(select id from public.rosters));
create policy "exports hospital scoped" on public.roster_exports for select to authenticated using(roster_id in(select id from public.rosters));
create policy "managers add approvals" on public.roster_approvals for insert to authenticated with check(actor_id=auth.uid() and roster_id in(select id from public.rosters));
create policy "authorised users add exports" on public.roster_exports for insert to authenticated with check(exported_by=auth.uid() and roster_id in(select id from public.rosters));
create policy "attendance scoped read" on public.attendance for select to authenticated using(assignment_id in(select sa.id from public.shift_assignments sa join public.nurses n on n.id=sa.nurse_id where n.profile_id=auth.uid() or public.is_system_admin() or (n.hospital_id=public.current_hospital_id() and (public.current_role()='hospital_admin' or (public.current_role()='sister' and n.ward_id=public.current_ward_id())))));
create policy "managers update scoped attendance" on public.attendance for all to authenticated using(assignment_id in(select sa.id from public.shift_assignments sa join public.wards w on w.id=sa.ward_id where public.is_system_admin() or (w.hospital_id=public.current_hospital_id() and (public.current_role()='hospital_admin' or (public.current_role()='sister' and w.id=public.current_ward_id()))))) with check(assignment_id in(select sa.id from public.shift_assignments sa join public.wards w on w.id=sa.ward_id where public.is_system_admin() or (w.hospital_id=public.current_hospital_id() and (public.current_role()='hospital_admin' or (public.current_role()='sister' and w.id=public.current_ward_id())))));
create policy "audit scoped read" on public.audit_logs for select to authenticated using(public.is_system_admin() or (public.current_role()='hospital_admin' and hospital_id=public.current_hospital_id()));
create policy "authenticated append audit" on public.audit_logs for insert to authenticated with check(actor_id=auth.uid() and (public.is_system_admin() or hospital_id=public.current_hospital_id()));

comment on table public.hospitals is 'Tenant boundary. Three sample hospitals are seeded; create real Auth users and link one Hospital Admin to each through profiles/hospital_users.';
