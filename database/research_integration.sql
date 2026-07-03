-- Research integration migration for Sri Lanka Nursing Officers Real-Time Duty Roster and Attendance Marking System
USE nursing_duty_management;

INSERT IGNORE INTO permissions(code,description) VALUES
('research.view','View research compliance mapping'),
('attendance.exception','Manage attendance exceptions'),
('qr.scan','Use QR attendance scanner');

INSERT IGNORE INTO role_permissions SELECT 1,id FROM permissions WHERE code IN ('research.view','attendance.exception','qr.scan');
INSERT IGNORE INTO role_permissions SELECT r.id,p.id FROM roles r JOIN permissions p WHERE r.name IN ('Hospital Admin','Matron/Chief Nursing Officer','Ward Sister','Attendance Officer') AND p.code IN ('research.view','attendance.exception','qr.scan');
INSERT IGNORE INTO role_permissions SELECT r.id,p.id FROM roles r JOIN permissions p WHERE r.name IN ('Report Officer','Auditor') AND p.code IN ('research.view');

CREATE TABLE IF NOT EXISTS shift_templates (
 id INT AUTO_INCREMENT PRIMARY KEY,
 code VARCHAR(30) UNIQUE NOT NULL,
 label VARCHAR(80) NOT NULL,
 start_time TIME NOT NULL,
 end_time TIME NOT NULL,
 overnight_flag TINYINT(1) DEFAULT 0,
 night_off_flag TINYINT(1) DEFAULT 0,
 reserve_flag TINYINT(1) DEFAULT 0,
 roster_family ENUM('ward','emergency','clinic','field','relief') DEFAULT 'ward',
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
INSERT IGNORE INTO shift_templates(code,label,start_time,end_time,overnight_flag,night_off_flag,reserve_flag,roster_family) VALUES
('MORNING','Morning','07:00:00','13:00:00',0,0,0,'ward'),
('EVENING','Evening','13:00:00','19:00:00',0,0,0,'ward'),
('NIGHT','Night','19:00:00','07:00:00',1,0,0,'ward'),
('NIGHT_OFF','Night Off / Post-night Rest','00:00:00','00:00:00',0,1,0,'relief'),
('RELIEF','Sleeping Substitute / Relief','00:00:00','00:00:00',0,0,1,'relief'),
('ETU_TRIAGE','ETU Triage','07:00:00','19:00:00',0,0,0,'emergency'),
('CLINIC_DAY','Clinic Day','08:00:00','16:00:00',0,0,0,'clinic');

CREATE TABLE IF NOT EXISTS staffing_rules (
 id INT AUTO_INCREMENT PRIMARY KEY,
 hospital_id INT NULL,
 ward_type VARCHAR(80) NOT NULL,
 bed_min INT DEFAULT 0,
 bed_max INT DEFAULT 999,
 required_morning INT DEFAULT 1,
 required_evening INT DEFAULT 1,
 required_night INT DEFAULT 1,
 required_skill VARCHAR(120),
 circular_ref VARCHAR(120),
 effective_from DATE NOT NULL,
 active TINYINT(1) DEFAULT 1
);

CREATE TABLE IF NOT EXISTS attendance_events (
 id BIGINT AUTO_INCREMENT PRIMARY KEY,
 nurse_id INT NOT NULL,
 hospital_id INT NULL,
 ward_id INT NULL,
 session_id INT NULL,
 event_time DATETIME NOT NULL,
 event_type ENUM('check_in','check_out','supervisor_attest') NOT NULL,
 source_mode ENUM('fingerprint','face','qr','mobile','manual','offline_sync') NOT NULL DEFAULT 'qr',
 device_code VARCHAR(80),
 offline_flag TINYINT(1) DEFAULT 0,
 confidence_score DECIMAL(5,2) NULL,
 created_by INT NULL,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(nurse_id) REFERENCES nurses(id),
 FOREIGN KEY(hospital_id) REFERENCES hospitals(id),
 FOREIGN KEY(ward_id) REFERENCES wards(id),
 FOREIGN KEY(session_id) REFERENCES duty_sessions(id) ON DELETE SET NULL,
 FOREIGN KEY(created_by) REFERENCES users(id) ON DELETE SET NULL,
 INDEX idx_attendance_event_time(event_time),
 INDEX idx_attendance_source(source_mode)
);

CREATE TABLE IF NOT EXISTS attendance_exceptions (
 id BIGINT AUTO_INCREMENT PRIMARY KEY,
 nurse_id INT NOT NULL,
 exception_date DATE NOT NULL,
 mismatch_type ENUM('missing_check_in','missing_check_out','wrong_unit','emergency_redeploy','offline_sync','other') DEFAULT 'other',
 requested_fix VARCHAR(255),
 reason TEXT,
 evidence_uri VARCHAR(255),
 status ENUM('pending','approved','rejected') DEFAULT 'pending',
 requested_by INT NULL,
 approved_by INT NULL,
 approved_at DATETIME NULL,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(nurse_id) REFERENCES nurses(id),
 FOREIGN KEY(requested_by) REFERENCES users(id) ON DELETE SET NULL,
 FOREIGN KEY(approved_by) REFERENCES users(id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS rate_tables (
 id INT AUTO_INCREMENT PRIMARY KEY,
 circular_no VARCHAR(80) NOT NULL,
 allowance_type ENUM('extra_duty','overtime','holiday','night') NOT NULL,
 grade VARCHAR(50) NOT NULL,
 hourly_rate DECIMAL(10,2) NOT NULL,
 effective_from DATE NOT NULL,
 effective_to DATE NULL,
 active TINYINT(1) DEFAULT 1
);
INSERT IGNORE INTO rate_tables(circular_no,allowance_type,grade,hourly_rate,effective_from) VALUES
('MOH-02-60-2025','extra_duty','Grade III',250.00,'2025-01-01'),
('MOH-02-60-2025','extra_duty','Grade II',300.00,'2025-01-01'),
('MOH-02-60-2025','extra_duty','Grade I',350.00,'2025-01-01'),
('MOH-02-60-2025','extra_duty','Special Grade',400.00,'2025-01-01');

CREATE TABLE IF NOT EXISTS extra_duty_claims (
 id BIGINT AUTO_INCREMENT PRIMARY KEY,
 nurse_id INT NOT NULL,
 week_start DATE NOT NULL,
 week_end DATE NOT NULL,
 total_hours DECIMAL(6,2) NOT NULL DEFAULT 0,
 threshold_hours DECIMAL(6,2) NOT NULL DEFAULT 36,
 payable_hours DECIMAL(6,2) NOT NULL DEFAULT 0,
 circular_ref VARCHAR(80),
 rate_table_id INT NULL,
 approval_status ENUM('draft','pending','approved','rejected','paid') DEFAULT 'draft',
 approved_by INT NULL,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(nurse_id) REFERENCES nurses(id),
 FOREIGN KEY(rate_table_id) REFERENCES rate_tables(id),
 FOREIGN KEY(approved_by) REFERENCES users(id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS devices (
 id INT AUTO_INCREMENT PRIMARY KEY,
 hospital_id INT NOT NULL,
 ward_id INT NULL,
 device_code VARCHAR(80) UNIQUE NOT NULL,
 device_type ENUM('qr_kiosk','fingerprint','mobile','tablet','web') DEFAULT 'qr_kiosk',
 status ENUM('active','inactive','maintenance') DEFAULT 'active',
 last_sync_at DATETIME NULL,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(hospital_id) REFERENCES hospitals(id),
 FOREIGN KEY(ward_id) REFERENCES wards(id)
);
INSERT IGNORE INTO devices(hospital_id,ward_id,device_code,device_type,status) VALUES (1,NULL,'QR-KIOSK-01','qr_kiosk','active');

CREATE TABLE IF NOT EXISTS policy_register (
 id INT AUTO_INCREMENT PRIMARY KEY,
 policy_area VARCHAR(100) NOT NULL,
 requirement TEXT NOT NULL,
 system_control TEXT NOT NULL,
 status ENUM('implemented','partial','planned') DEFAULT 'implemented',
 source_note VARCHAR(255),
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
INSERT INTO policy_register(policy_area,requirement,system_control,status,source_note) VALUES
('Attendance register','Maintain verifiable arrival and departure record','attendance + attendance_events + audit_logs','implemented','Establishments Code / DH Manual'),
('Duty roster ownership','Ward Sister or In-charge Nursing Officer prepares and displays roster','roster.php, duty_sessions, role permissions','implemented','DH Manual'),
('Extra duty and leave registers','Keep extra-duty and leave evidence','leave_requests, extra_duty_claims, rate_tables','partial','DH Manual and MOH circular references'),
('QR-only caution','QR should be secondary/fallback, not sole policy mode','qr_attendance.php logs source_mode=qr and exceptions','implemented','Research recommendation'),
('PDPA privacy','Special-category biometric data requires strict controls','RBAC, audit_logs, source mode, minimal QR data','partial','PDPA/eHealth standards');
