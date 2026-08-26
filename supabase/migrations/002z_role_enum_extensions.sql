-- Enum changes are isolated because PostgreSQL requires newly added values to be committed
-- before later migrations use them in policies, indexes or constraints.
alter type public.app_role add value if not exists 'super_admin';
alter type public.app_role add value if not exists 'hospital_admin';
alter type public.roster_status add value if not exists 'generated';
alter type public.roster_status add value if not exists 'sister_review';
alter type public.roster_status add value if not exists 'admin_review';
alter type public.roster_status add value if not exists 'locked';
alter type public.roster_status add value if not exists 'archived';
