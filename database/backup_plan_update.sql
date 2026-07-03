-- Backup plan update for existing Nursing Duty Management databases
-- Run this once after copying the updated project files.
USE nursing_duty_management;

INSERT IGNORE INTO permissions(code,description) VALUES
('backup.manage','Manage system backups');

-- Admin-only backup management permission.
INSERT IGNORE INTO role_permissions(role_id,permission_id)
SELECT r.id,p.id FROM roles r JOIN permissions p
WHERE r.name IN ('Super Admin','Hospital Admin')
AND p.code IN ('backup.manage');

INSERT INTO settings(setting_key,setting_value,description) VALUES
('backup_frequency','Daily 11:00 PM + before every deployment','Recommended backup schedule'),
('backup_retention_days','14','Local backup retention period in days'),
('backup_rpo','24 hours','Maximum acceptable data loss window'),
('backup_rto','2 hours','Target time to restore the system'),
('backup_offsite_location','External drive / secure cloud storage','Where downloaded backup copies should be stored')
ON DUPLICATE KEY UPDATE setting_value=VALUES(setting_value), description=VALUES(description);
