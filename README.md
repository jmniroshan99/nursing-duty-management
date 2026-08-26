# NurseFlow Duty Management

A modern, Netlify-ready nursing duty management starter built with React, Vite, TypeScript, Tailwind CSS, Netlify Functions and Supabase.

## Included

- Fully refreshed responsive login, application shell and dashboard UI
- Complete interfaces for rosters, nurses, leave, attendance, reports and settings
- Unified accessible light/dark design system with mobile navigation
- Admin, Sister, Doctor and Nurse role preview
- Automatic duty assignment function with workload, skills, availability and night-duty scoring
- Draft → Review → Approval → Published roster workflow foundation
- Ward coverage, attendance and staffing charts
- PWA configuration for mobile installation
- Supabase PostgreSQL schema with Row Level Security policies
- Netlify redirects, security headers and TypeScript functions
- Demo mode that works before Supabase is connected

## Quick start on Windows

1. Install Node.js LTS.
2. Open this folder in Command Prompt.
3. Run `npm install`.
4. Copy `.env.example` to `.env` and add Supabase values (optional for demo UI).
5. Run `npm run dev`.

## Connect Supabase

1. Create a free Supabase project.
2. Open SQL Editor and run `supabase/migrations/001_initial_schema.sql`.
3. Run the remaining migrations in filename order, including `002z_role_enum_extensions.sql` before `003_multi_hospital_rbac_monthly_roster.sql`.
4. Add the project URL and anon key to `.env`.
5. Never put `SUPABASE_SERVICE_ROLE_KEY` in any `VITE_` variable; keep it only in Netlify server environment variables.
6. Create the three real Hospital Admin Auth accounts and link each profile to its seeded hospital.

## Deploy to Netlify

1. Push this folder to a GitHub repository.
2. In Netlify choose **Add new project → Import from Git**.
3. Build command: `npm run build`.
4. Publish directory: `dist`.
5. Functions directory: `netlify/functions`.
6. Add environment variables from `.env.example` in Netlify project settings.
7. Deploy.

The included `netlify.toml` normally detects these settings automatically.

## Automatic roster engine

The monthly engine is in `netlify/functions/generate-roster.ts`. It validates the authenticated manager, hospital/ward scope, availability, approved leave, medical restrictions, skills, monthly hours, consecutive days, night-duty limits and fairness. In connected mode, replace the included deterministic demonstration workforce with scoped Supabase queries and save approved drafts through a transaction/RPC.

## Roles and scope

- Super Admin: all hospitals, administrators, rules, rosters, reports and audit activity.
- Hospital Admin: one hospital; manages wards/nurses and approves, publishes, locks and exports rosters.
- Sister: one ward; manages availability/leave and generates, edits, exports and submits ward drafts.
- Nurse: personal and published ward roster, availability, leave and swap requests.
- Doctor: read-only published ward coverage.

The seeded organisation contains Colombo General Hospital, Kandy Teaching Hospital and Galle District Hospital. Each seeded ward identifies one Sister and a capacity of 10 active nurses. Supabase RLS is the authoritative access boundary; the role preview in the demonstration UI is not a substitute for real Auth profiles.

## Security checklist before production

- Enable email confirmation or admin-created accounts in Supabase Auth.
- Review every RLS policy using test accounts for all five roles.
- Keep the service-role key server-side only.
- Add rate limiting and input validation to write functions.
- Record roster changes in `audit_logs`.
- Configure backups and a data-retention policy suitable for your hospital.

## Demo login

- Email: `admin@nurseflow.lk`
- Password: `nurseflow123`

Demo credentials are UI-only and must be removed when Supabase Auth is connected.

## UI refresh notes

The interface uses one consolidated design system in `src/styles.css`. The earlier overlapping theme blocks were removed to prevent button, card, dark-mode and responsive-layout conflicts. All module screens now share reusable headings, status indicators, tables, controls and feedback notifications.
