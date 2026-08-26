create table if not exists public.nurse_availability (
 id uuid primary key default uuid_generate_v4(),
 nurse_id uuid not null references public.nurses(id) on delete cascade,
 availability_date date not null,
 status text not null default 'available',
 notes text
);

create table if not exists public.nurse_skills (
 id uuid primary key default uuid_generate_v4(),
 nurse_id uuid not null references public.nurses(id) on delete cascade,
 skill text not null
);

create table if not exists public.hospital_rules (
 id uuid primary key default uuid_generate_v4(),
 rule_name text not null,
 rule_value jsonb not null default '{}'
);

create table if not exists public.roster_history (
 id uuid primary key default uuid_generate_v4(),
 roster_id uuid references public.rosters(id) on delete cascade,
 generated_at timestamptz default now(),
 algorithm text,
 fairness_score numeric(5,2)
);
