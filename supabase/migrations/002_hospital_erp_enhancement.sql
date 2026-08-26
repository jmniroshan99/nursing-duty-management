-- NurseFlow Hospital ERP Enhancement Schema
create table if not exists wards (
 id uuid primary key default gen_random_uuid(),
 name text not null,
 department text,
 required_staff integer default 0
);

create table if not exists nurse_skills (
 id uuid primary key default gen_random_uuid(),
 nurse_id uuid,
 skill_name text not null
);

create table if not exists leave_requests (
 id uuid primary key default gen_random_uuid(),
 nurse_id uuid,
 start_date date,
 end_date date,
 status text default 'Pending'
);

create table if not exists roster_assignments (
 id uuid primary key default gen_random_uuid(),
 nurse_id uuid,
 ward_id uuid,
 duty_date date,
 shift_type text,
 status text default 'Generated'
);

create table if not exists audit_logs (
 id uuid primary key default gen_random_uuid(),
 action text,
 user_id uuid,
 created_at timestamptz default now()
);
