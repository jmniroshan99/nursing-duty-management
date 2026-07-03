-- Default access privileges for Nurse, Sister, Doctor, and Admin
-- Run this on an existing database. Fresh installs already include these changes in database/schema.sql.
USE nursing_duty_management;

-- Keep older database role name compatible with the new default wording.
UPDATE roles SET name='Doctor', description='Duty and clinical support viewer' WHERE name='Doctor Viewer';

INSERT IGNORE INTO permissions(code,description) VALUES
('*','All permissions'),
('dashboard.view','View dashboard'),
('users.view','View users'),
('users.manage','Manage users'),
('hospitals.view','View hospitals'),
('hospitals.manage','Manage hospitals'),
('wards.view','View wards'),
('wards.manage','Manage wards'),
('nurses.view','View nurses'),
('nurses.manage','Manage nurses'),
('doctors.view','View doctor directory'),
('doctors.manage','Manage doctor records'),
('roster.view','View rosters'),
('roster.manage','Manage rosters'),
('attendance.view','View attendance'),
('attendance.manage','Manage attendance'),
('leave.view','View leave'),
('leave.request','Request leave'),
('leave.approve','Approve leave'),
('shift_change.view','View shift changes'),
('shift_change.request','Request shift change'),
('shift_change.approve','Approve shift change'),
('emergency.view','View emergencies'),
('emergency.manage','Allocate emergency duty'),
('reports.view','View reports'),
('audit.view','View audit logs'),
('settings.manage','Manage settings'),
('notifications.view','View notifications'),
('research.view','View research compliance mapping'),
('attendance.exception','Manage attendance exceptions'),
('qr.scan','Use QR attendance scanner'),
('backup.manage','Manage system backups');

-- Admin / Super Admin: full system access.
INSERT IGNORE INTO role_permissions(role_id,permission_id)
SELECT r.id,p.id FROM roles r JOIN permissions p WHERE r.name='Super Admin' AND p.code='*';

-- Hospital Admin / Matron: full operational management except wildcard super-admin ownership.
INSERT IGNORE INTO role_permissions(role_id,permission_id)
SELECT r.id,p.id FROM roles r JOIN permissions p
WHERE r.name IN ('Hospital Admin','Matron/Chief Nursing Officer')
AND p.code IN ('dashboard.view','users.view','users.manage','hospitals.view','hospitals.manage','wards.view','wards.manage','nurses.view','nurses.manage','doctors.view','doctors.manage','roster.view','roster.manage','attendance.view','attendance.manage','leave.view','leave.approve','shift_change.view','shift_change.approve','emergency.view','emergency.manage','reports.view','audit.view','settings.manage','backup.manage','notifications.view','research.view','attendance.exception','qr.scan');

-- Sister: ward-level nursing supervisor access.
INSERT IGNORE INTO role_permissions(role_id,permission_id)
SELECT r.id,p.id FROM roles r JOIN permissions p
WHERE r.name='Ward Sister'
AND p.code IN ('dashboard.view','wards.view','nurses.view','doctors.view','roster.view','roster.manage','attendance.view','attendance.manage','leave.view','leave.approve','shift_change.view','shift_change.approve','emergency.view','emergency.manage','reports.view','notifications.view','research.view','attendance.exception','qr.scan');

-- Nurse: self-service access. PHP pages additionally restrict Nurse role to own roster/leave/attendance records.
INSERT IGNORE INTO role_permissions(role_id,permission_id)
SELECT r.id,p.id FROM roles r JOIN permissions p
WHERE r.name='Nurse'
AND p.code IN ('dashboard.view','roster.view','attendance.view','leave.view','leave.request','shift_change.view','shift_change.request','emergency.view','notifications.view');

-- Doctor: read-only clinical/duty visibility.
INSERT IGNORE INTO role_permissions(role_id,permission_id)
SELECT r.id,p.id FROM roles r JOIN permissions p
WHERE r.name='Doctor'
AND p.code IN ('dashboard.view','wards.view','nurses.view','doctors.view','roster.view','attendance.view','emergency.view','reports.view','notifications.view');

-- Simple default demo accounts. Password for all: Admin@123
INSERT INTO users(hospital_id,role_id,username,full_name,email,phone,password,status)
SELECT 1,r.id,'sister','Ward Sister Demo','sister@wdh.gov.lk','0776000001','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active'
FROM roles r WHERE r.name='Ward Sister' AND NOT EXISTS (SELECT 1 FROM users WHERE username='sister');

INSERT INTO nurses(user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status)
SELECT u.id,1,3,'SIS001','Ward Sister Demo','198500001V','Ward Sister','Special Grade','Female','0776000001','sister@wdh.gov.lk','2015-01-01',40,'active'
FROM users u WHERE u.username='sister' AND NOT EXISTS (SELECT 1 FROM nurses WHERE employee_no='SIS001');

INSERT INTO users(hospital_id,role_id,username,full_name,email,phone,password,status)
SELECT 1,r.id,'doctor','Doctor Demo','doctor@wdh.gov.lk','0719000006','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active'
FROM roles r WHERE r.name='Doctor' AND NOT EXISTS (SELECT 1 FROM users WHERE username='doctor');

INSERT INTO doctors(user_id,hospital_id,doctor_no,full_name,specialization,phone,email,status)
SELECT u.id,1,'DR006','Doctor Demo','Medical Officer','0719000006','doctor@wdh.gov.lk','active'
FROM users u WHERE u.username='doctor' AND NOT EXISTS (SELECT 1 FROM doctors WHERE doctor_no='DR006');

INSERT INTO users(hospital_id,role_id,username,full_name,email,phone,password,status)
SELECT 1,r.id,'nurse','Nurse Demo','nurse@wdh.gov.lk','0776000002','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active'
FROM roles r WHERE r.name='Nurse' AND NOT EXISTS (SELECT 1 FROM users WHERE username='nurse');

INSERT INTO nurses(user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status)
SELECT u.id,1,1,'NO999','Nurse Demo','199500999V','Nursing Officer','Grade II','Female','0776000002','nurse@wdh.gov.lk','2024-01-01',40,'active'
FROM users u WHERE u.username='nurse' AND NOT EXISTS (SELECT 1 FROM nurses WHERE employee_no='NO999');


-- Backup plan default settings for existing databases.
INSERT INTO settings(setting_key,setting_value,description) VALUES
('backup_frequency','Daily 11:00 PM + before every deployment','Recommended backup schedule'),
('backup_retention_days','14','Local backup retention period in days'),
('backup_rpo','24 hours','Maximum acceptable data loss window'),
('backup_rto','2 hours','Target time to restore the system'),
('backup_offsite_location','External drive / secure cloud storage','Where downloaded backup copies should be stored')
ON DUPLICATE KEY UPDATE setting_value=VALUES(setting_value), description=VALUES(description);
