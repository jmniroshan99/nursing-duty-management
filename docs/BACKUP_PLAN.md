# Nursing Duty Management System - Backup and Recovery Plan

## 1. Purpose
This plan protects the Nursing Duty Management System from accidental data loss, database corruption, wrong SQL imports, server failure, and failed updates.

## 2. What must be backed up
- MySQL database: users, roles, permissions, hospitals, wards, doctors, nurses, duty rosters, attendance, leave, shift changes, emergency duties, settings, notifications, audit logs, research integration tables.
- Uploaded files: `uploads/` and any future report/attachment folders.
- Configuration files: `config/config.php`, `config/app.php`.
- Application source code before major changes.
- Important generated reports that must be kept outside the system.

## 3. Backup schedule
- Daily full database backup: 11:00 PM, after ward duty updates are completed.
- Manual backup: before access privilege changes, SQL imports, UI changes, or deployment.
- Weekly full project ZIP: database backup + uploads + source code.
- Monthly restore test: restore one backup into a separate test database.

## 4. Retention
- Local backups: keep 14 days.
- Weekly external copies: keep 8 weeks.
- Monthly archive copies: keep 12 months.

## 5. Storage
- Local backup folder: `storage/backups/`.
- Do not store the only copy on the same computer.
- Copy the newest backup to an external drive or secure cloud storage.
- For hospital use, encrypt external/cloud backups and restrict access to authorized Admin users only.

## 6. Admin backup module
Admin can open **Backup Plan** from the sidebar and:
- create a manual database backup,
- download backup files,
- delete old backup files,
- view the backup policy and recovery steps.

Every backup create/download/delete action is saved in Audit Logs.

## 7. Recovery target
- RPO: 24 hours maximum acceptable data loss.
- RTO: 2 hours target time to restore the system.

## 8. Restore checklist
1. Stop new data entry in the system.
2. Copy the damaged database before replacing it, if possible.
3. Create a temporary database in phpMyAdmin or MySQL command line.
4. Import the selected `.sql` backup.
5. Check login, user roles, nurses, rosters, attendance, leave, reports, and audit logs.
6. Replace the damaged database only after the test restore is verified.
7. Record the incident and recovery time.

## 9. Recommended Windows Task Scheduler command
Use `scripts/backup_mysql.bat` and set it to run daily at 11:00 PM. Update the XAMPP/MySQL path and password if your computer uses different settings.

## 10. Emergency rules
- Never overwrite the live database without testing the backup first.
- Never keep backup files publicly accessible.
- Never share backup files through WhatsApp or public email without encryption.
- Always create a fresh backup before making a risky change.
