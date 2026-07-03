# Weeraketiya Divisional Hospital - Nursing Duty Management System

## Default logins after importing `database/schema.sql`

All demo accounts use this password: `Admin@123`

| Username | Default role | Main access |
|---|---|---|
| `admin` | Super Admin | Full system access: users, hospitals, wards, nurses, doctors, roster, attendance, leave approvals, shift approvals, emergency duty, reports, audit logs, settings. |
| `sister` | Ward Sister | Ward-level nursing supervisor access: nurses/wards view, roster create/manage, attendance manage, leave/shift approval, emergency allocation, reports. |
| `doctor` | Doctor | Read-only clinical/duty visibility: dashboard, wards, nurses, doctors, roster, attendance, emergency duties, reports. |
| `nurse` | Nurse | Self-service access: own roster, own attendance, own leave request, own shift-change request, own emergency allocations, notifications. |

Existing seed users also remain available:

- `doctor01` - `doctor05` / `Admin@123`
- `nurse01` - `nurse50` / `Admin@123`

## Included seed data

- 10 hospitals
- Main hospital: Weeraketiya Divisional Hospital
- 10 wards
- 52 nurses including the new `sister` and `nurse` demo accounts
- 6 doctors including the new `doctor` demo account
- Multi-session duty table `duty_sessions`

## Applying access privileges to an existing database

For a fresh install, import `database/schema.sql`.

For an already-created database, import this migration after your existing schema:

```sql
SOURCE database/default_access_privileges.sql;
```

This migration adds/updates the default Nurse, Ward Sister, Doctor, and Admin access mappings and creates the simple demo usernames above.

## Research Integration Added

This build maps the uploaded Sri Lanka nursing roster research into system features: ward-level duty sessions, QR as supervised secondary attendance mode, attendance events, supervisor-certified exceptions, extra duty/rate tables, staffing rules, policy register, and research compliance dashboard.

Import order:
1. `database/schema.sql` for a fresh database, or
2. `database/research_integration.sql` if your database already exists.
3. `database/default_access_privileges.sql` if your database already exists and you only want to add the new default role privileges.

Main pages:
- `research_alignment.php`
- `qr_attendance.php`
- `attendance_exceptions.php`

QR value examples: `NO001` or `{ "employee_no": "NO001" }`.

## UI fix v3
- Fixed giant SVG/search/logout icon issue by adding hard width/height attributes and CSS guards.
- Added stylesheet cache-busting in `includes/header.php`, so browsers load the newest UI CSS.
- Improved dark-mode logout visibility and protected visited logout links from turning purple.

## Backup Plan Added

This build includes an Admin-only backup plan module.

Main files:
- `backup.php` - Admin backup dashboard with manual database backup, download, delete, policy, and recovery steps.
- `database/backup_plan_update.sql` - migration for existing databases.
- `docs/BACKUP_PLAN.md` - full backup and recovery plan.
- `scripts/backup_mysql.bat` - Windows/XAMPP scheduled backup script.
- `scripts/backup_mysql.sh` - Linux/macOS scheduled backup script.
- `storage/backups/` - protected local backup folder.

For an existing database, import:

```sql
SOURCE database/backup_plan_update.sql;
```

Default policy:
- Daily full database backup at 11:00 PM.
- Manual backup before every major update/import.
- Local retention: 14 days.
- External/off-site copy: weekly.
- Restore test: monthly.

Only Super Admin / Hospital Admin can access `backup.php`. Backup create, download, and delete actions are recorded in Audit Logs.
