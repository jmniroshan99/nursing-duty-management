CREATE DATABASE IF NOT EXISTS nursing_duty_management CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE nursing_duty_management;

CREATE TABLE roles (id INT AUTO_INCREMENT PRIMARY KEY, name VARCHAR(80) UNIQUE NOT NULL, description VARCHAR(255));
CREATE TABLE permissions (id INT AUTO_INCREMENT PRIMARY KEY, code VARCHAR(80) UNIQUE NOT NULL, description VARCHAR(255));
CREATE TABLE role_permissions (role_id INT NOT NULL, permission_id INT NOT NULL, PRIMARY KEY(role_id,permission_id), FOREIGN KEY(role_id) REFERENCES roles(id) ON DELETE CASCADE, FOREIGN KEY(permission_id) REFERENCES permissions(id) ON DELETE CASCADE);
CREATE TABLE hospitals (id INT AUTO_INCREMENT PRIMARY KEY, code VARCHAR(20) UNIQUE NOT NULL, name VARCHAR(150) NOT NULL, district VARCHAR(80), province VARCHAR(80), phone VARCHAR(30), address TEXT, status ENUM('active','inactive') DEFAULT 'active', created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP);
CREATE TABLE wards (id INT AUTO_INCREMENT PRIMARY KEY, hospital_id INT NOT NULL, code VARCHAR(20) NOT NULL, name VARCHAR(100) NOT NULL, ward_type VARCHAR(80), required_morning INT DEFAULT 1, required_evening INT DEFAULT 1, required_night INT DEFAULT 1, status ENUM('active','inactive') DEFAULT 'active', UNIQUE(hospital_id,code), FOREIGN KEY(hospital_id) REFERENCES hospitals(id));
CREATE TABLE users (id INT AUTO_INCREMENT PRIMARY KEY, hospital_id INT NULL, role_id INT NOT NULL, username VARCHAR(60) UNIQUE NOT NULL, full_name VARCHAR(120) NOT NULL, email VARCHAR(120), phone VARCHAR(30), password VARCHAR(255) NOT NULL, status ENUM('active','inactive') DEFAULT 'active', last_login DATETIME NULL, created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, FOREIGN KEY(hospital_id) REFERENCES hospitals(id), FOREIGN KEY(role_id) REFERENCES roles(id));
CREATE TABLE nurses (id INT AUTO_INCREMENT PRIMARY KEY, user_id INT NULL UNIQUE, hospital_id INT NOT NULL, ward_id INT NULL, employee_no VARCHAR(30) UNIQUE NOT NULL, full_name VARCHAR(120) NOT NULL, nic VARCHAR(20) UNIQUE, designation VARCHAR(80) DEFAULT 'Nursing Officer', grade VARCHAR(30), gender ENUM('Female','Male','Other'), phone VARCHAR(30), email VARCHAR(120), emergency_contact VARCHAR(120), address TEXT, profile_photo VARCHAR(255), preferred_shift VARCHAR(50), skills TEXT, qualifications TEXT, language_preference VARCHAR(30) DEFAULT 'English', notification_preference VARCHAR(30) DEFAULT 'App', joined_date DATE, max_hours_week DECIMAL(5,2) DEFAULT 40, status ENUM('active','inactive') DEFAULT 'active', FOREIGN KEY(user_id) REFERENCES users(id), FOREIGN KEY(hospital_id) REFERENCES hospitals(id), FOREIGN KEY(ward_id) REFERENCES wards(id));
CREATE TABLE doctors (id INT AUTO_INCREMENT PRIMARY KEY, user_id INT NULL UNIQUE, hospital_id INT NOT NULL, doctor_no VARCHAR(30) UNIQUE NOT NULL, full_name VARCHAR(120) NOT NULL, specialization VARCHAR(100), phone VARCHAR(30), email VARCHAR(120), status ENUM('active','inactive') DEFAULT 'active', created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, FOREIGN KEY(user_id) REFERENCES users(id), FOREIGN KEY(hospital_id) REFERENCES hospitals(id));
CREATE TABLE shifts (id INT AUTO_INCREMENT PRIMARY KEY, code VARCHAR(10) UNIQUE NOT NULL, name VARCHAR(50) NOT NULL, start_time TIME NOT NULL, end_time TIME NOT NULL, hours DECIMAL(4,2) NOT NULL, is_night TINYINT(1) DEFAULT 0, color VARCHAR(10) DEFAULT '#087f8c');
CREATE TABLE duty_rosters (id INT AUTO_INCREMENT PRIMARY KEY, nurse_id INT NOT NULL, hospital_id INT NOT NULL, ward_id INT NOT NULL, shift_id INT NOT NULL, duty_date DATE NOT NULL, status ENUM('scheduled','completed','cancelled') DEFAULT 'scheduled', notes VARCHAR(255), assigned_by INT NOT NULL, created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, UNIQUE(nurse_id,duty_date), INDEX(duty_date,ward_id), FOREIGN KEY(nurse_id) REFERENCES nurses(id), FOREIGN KEY(hospital_id) REFERENCES hospitals(id), FOREIGN KEY(ward_id) REFERENCES wards(id), FOREIGN KEY(shift_id) REFERENCES shifts(id), FOREIGN KEY(assigned_by) REFERENCES users(id));
CREATE TABLE duty_sessions (id INT AUTO_INCREMENT PRIMARY KEY, duty_id INT NULL, nurse_id INT NOT NULL, hospital_id INT NULL, ward_id INT NOT NULL, session_date DATE NOT NULL, session_name VARCHAR(50) NOT NULL, start_time TIME NOT NULL, end_time TIME NOT NULL, duty_type VARCHAR(50) DEFAULT 'General', status ENUM('assigned','in_progress','completed','cancelled') DEFAULT 'assigned', notes TEXT NULL, created_by INT NULL, created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP, INDEX(nurse_id,session_date), INDEX(ward_id,session_date), FOREIGN KEY(duty_id) REFERENCES duty_rosters(id) ON DELETE SET NULL, FOREIGN KEY(nurse_id) REFERENCES nurses(id), FOREIGN KEY(hospital_id) REFERENCES hospitals(id), FOREIGN KEY(ward_id) REFERENCES wards(id), FOREIGN KEY(created_by) REFERENCES users(id));
CREATE TABLE attendance (id INT AUTO_INCREMENT PRIMARY KEY, nurse_id INT NOT NULL, roster_id INT NULL, attendance_date DATE NOT NULL, check_in DATETIME NULL, check_out DATETIME NULL, status ENUM('present','late','absent','leave') DEFAULT 'present', late_minutes INT DEFAULT 0, overtime_minutes INT DEFAULT 0, remarks VARCHAR(255), marked_by INT, UNIQUE(nurse_id,attendance_date), FOREIGN KEY(nurse_id) REFERENCES nurses(id), FOREIGN KEY(roster_id) REFERENCES duty_rosters(id), FOREIGN KEY(marked_by) REFERENCES users(id));
CREATE TABLE leave_requests (id INT AUTO_INCREMENT PRIMARY KEY, nurse_id INT NOT NULL, leave_type VARCHAR(50) NOT NULL, start_date DATE NOT NULL, end_date DATE NOT NULL, reason TEXT, status ENUM('pending','approved','rejected') DEFAULT 'pending', reviewed_by INT NULL, reviewed_at DATETIME NULL, review_note VARCHAR(255), created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, FOREIGN KEY(nurse_id) REFERENCES nurses(id), FOREIGN KEY(reviewed_by) REFERENCES users(id));
CREATE TABLE shift_change_requests (id INT AUTO_INCREMENT PRIMARY KEY, roster_id INT NOT NULL, nurse_id INT NOT NULL, requested_shift_id INT NULL, swap_nurse_id INT NULL, reason TEXT, status ENUM('pending','approved','rejected') DEFAULT 'pending', reviewed_by INT NULL, reviewed_at DATETIME NULL, created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, FOREIGN KEY(roster_id) REFERENCES duty_rosters(id), FOREIGN KEY(nurse_id) REFERENCES nurses(id), FOREIGN KEY(requested_shift_id) REFERENCES shifts(id), FOREIGN KEY(swap_nurse_id) REFERENCES nurses(id), FOREIGN KEY(reviewed_by) REFERENCES users(id));
CREATE TABLE emergency_duties (id INT AUTO_INCREMENT PRIMARY KEY, hospital_id INT NOT NULL, ward_id INT NOT NULL, nurse_id INT NOT NULL, shift_id INT NOT NULL, duty_date DATE NOT NULL, reason VARCHAR(255) NOT NULL, status ENUM('assigned','accepted','completed','cancelled') DEFAULT 'assigned', assigned_by INT NOT NULL, created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, FOREIGN KEY(hospital_id) REFERENCES hospitals(id), FOREIGN KEY(ward_id) REFERENCES wards(id), FOREIGN KEY(nurse_id) REFERENCES nurses(id), FOREIGN KEY(shift_id) REFERENCES shifts(id), FOREIGN KEY(assigned_by) REFERENCES users(id));
CREATE TABLE notifications (id INT AUTO_INCREMENT PRIMARY KEY, user_id INT NOT NULL, title VARCHAR(120) NOT NULL, message TEXT NOT NULL, is_read TINYINT(1) DEFAULT 0, created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE);
CREATE TABLE audit_logs (id BIGINT AUTO_INCREMENT PRIMARY KEY, user_id INT NULL, action VARCHAR(100) NOT NULL, entity_type VARCHAR(80), entity_id INT NULL, details TEXT, ip_address VARCHAR(45), created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, INDEX(created_at), FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE SET NULL);
CREATE TABLE holidays (id INT AUTO_INCREMENT PRIMARY KEY, holiday_date DATE UNIQUE NOT NULL, name VARCHAR(120) NOT NULL, is_public TINYINT(1) DEFAULT 1);
CREATE TABLE settings (id INT AUTO_INCREMENT PRIMARY KEY, setting_key VARCHAR(100) UNIQUE NOT NULL, setting_value TEXT, description VARCHAR(255), updated_by INT NULL, updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP, FOREIGN KEY(updated_by) REFERENCES users(id));

INSERT INTO roles(name,description) VALUES ('Super Admin','Full system access'),('Hospital Admin','Hospital administration'),('Matron/Chief Nursing Officer','Nursing operations'),('Ward Sister','Ward management'),('Nurse','Self-service'),('HR Officer','Staff and leave'),('Attendance Officer','Attendance management'),('Report Officer','Reporting'),('Auditor','Read-only audit'),('Doctor','Duty and clinical support viewer');
INSERT INTO permissions(code,description) VALUES ('*','All permissions'),('dashboard.view','View dashboard'),('users.view','View users'),('users.manage','Manage users'),('hospitals.view','View hospitals'),('hospitals.manage','Manage hospitals'),('wards.view','View wards'),('wards.manage','Manage wards'),('nurses.view','View nurses'),('nurses.manage','Manage nurses'),('roster.view','View rosters'),('roster.manage','Manage rosters'),('attendance.view','View attendance'),('attendance.manage','Manage attendance'),('leave.view','View leave'),('leave.request','Request leave'),('leave.approve','Approve leave'),('shift_change.view','View shift changes'),('shift_change.request','Request shift change'),('shift_change.approve','Approve shift change'),('emergency.view','View emergencies'),('emergency.manage','Allocate emergency duty'),('reports.view','View reports'),('audit.view','View audit logs'),('doctors.view','View doctor directory'),('doctors.manage','Manage doctor records'),('notifications.view','View notifications'),('settings.manage','Manage settings'),('backup.manage','Manage system backups');
INSERT INTO role_permissions SELECT 1,id FROM permissions WHERE code='*';
INSERT INTO role_permissions SELECT r.id,p.id FROM roles r JOIN permissions p WHERE r.name IN ('Hospital Admin','Matron/Chief Nursing Officer') AND p.code IN ('dashboard.view','users.view','users.manage','hospitals.view','hospitals.manage','wards.view','wards.manage','nurses.view','nurses.manage','doctors.view','doctors.manage','roster.view','roster.manage','attendance.view','attendance.manage','leave.view','leave.approve','shift_change.view','shift_change.approve','emergency.view','emergency.manage','reports.view','audit.view','settings.manage','backup.manage','notifications.view');
INSERT INTO role_permissions SELECT r.id,p.id FROM roles r JOIN permissions p WHERE r.name='Ward Sister' AND p.code IN ('dashboard.view','wards.view','nurses.view','doctors.view','roster.view','roster.manage','attendance.view','attendance.manage','leave.view','leave.approve','shift_change.view','shift_change.approve','emergency.view','emergency.manage','reports.view','notifications.view');
INSERT INTO role_permissions SELECT r.id,p.id FROM roles r JOIN permissions p WHERE r.name='Nurse' AND p.code IN ('dashboard.view','roster.view','attendance.view','leave.view','leave.request','shift_change.view','shift_change.request','emergency.view','notifications.view');
INSERT INTO role_permissions SELECT r.id,p.id FROM roles r JOIN permissions p WHERE r.name='HR Officer' AND p.code IN ('dashboard.view','users.view','nurses.view','nurses.manage','leave.view','leave.approve','reports.view','notifications.view');
INSERT INTO role_permissions SELECT r.id,p.id FROM roles r JOIN permissions p WHERE r.name='Attendance Officer' AND p.code IN ('dashboard.view','nurses.view','roster.view','attendance.view','attendance.manage','reports.view','notifications.view');
INSERT INTO role_permissions SELECT r.id,p.id FROM roles r JOIN permissions p WHERE r.name='Report Officer' AND p.code IN ('dashboard.view','hospitals.view','wards.view','nurses.view','doctors.view','roster.view','attendance.view','leave.view','reports.view','notifications.view');
INSERT INTO role_permissions SELECT r.id,p.id FROM roles r JOIN permissions p WHERE r.name='Auditor' AND p.code IN ('dashboard.view','reports.view','audit.view','notifications.view');
INSERT INTO role_permissions SELECT r.id,p.id FROM roles r JOIN permissions p WHERE r.name='Doctor' AND p.code IN ('dashboard.view','wards.view','nurses.view','doctors.view','roster.view','attendance.view','emergency.view','reports.view','notifications.view');
INSERT INTO hospitals(id,code,name,district,province,phone,address,status) VALUES
(1,'WDH','Weeraketiya Divisional Hospital','Hambantota','Southern','047-2245678','Weeraketiya, Hambantota','active'),
(2,'THK','Tangalle Base Hospital','Hambantota','Southern','047-2240001','Tangalle','active'),
(3,'BHH','Hambantota District General Hospital','Hambantota','Southern','047-2220001','Hambantota','active'),
(4,'DKH','Dickwella District Hospital','Matara','Southern','041-2250001','Dickwella','active'),
(5,'MTH','Matara General Hospital','Matara','Southern','041-2220001','Matara','active'),
(6,'EMH','Embilipitiya District General Hospital','Ratnapura','Sabaragamuwa','045-2260001','Embilipitiya','active'),
(7,'KTH','Kataragama District Hospital','Monaragala','Uva','047-2230001','Kataragama','active'),
(8,'BLH','Beliatta District Hospital','Hambantota','Southern','047-2250001','Beliatta','active'),
(9,'WLH','Walasmulla Base Hospital','Hambantota','Southern','047-2260001','Walasmulla','active'),
(10,'VRH','Viraketiya Rural Hospital','Hambantota','Southern','047-2270001','Viraketiya','active');
INSERT INTO wards(id,hospital_id,code,name,ward_type,required_morning,required_evening,required_night,status) VALUES
(1,1,'OPD','Out Patient Department','OPD',4,3,2,'active'),
(2,1,'EMR','Emergency Treatment Unit','Emergency',5,4,3,'active'),
(3,1,'MED','Medical Ward','Medical',6,4,3,'active'),
(4,1,'SUR','Surgical Ward','Surgical',5,4,3,'active'),
(5,1,'PED','Paediatric Ward','Paediatric',4,3,2,'active'),
(6,1,'MAT','Maternity Ward','Maternity',5,4,3,'active'),
(7,1,'OBS','Observation Ward','Observation',4,3,2,'active'),
(8,1,'OT','Operation Theatre','Theatre',3,3,2,'active'),
(9,1,'ICU','High Dependency Unit','Critical Care',3,3,3,'active'),
(10,1,'CLN','Clinic Unit','Clinic',4,2,1,'active');
INSERT INTO shifts(code,name,start_time,end_time,hours,is_night,color) VALUES ('M','Morning','07:00','13:00',6,0,'#0ba5a5'),('A','Afternoon','13:00','17:00',4,0,'#0ea5e9'),('E','Evening','17:00','21:00',4,0,'#f59e0b'),('N','Night','21:00','07:00',10,1,'#4557b8'),('EM','Emergency','00:00','23:59',12,0,'#ef4444'),('OT','OT','08:00','14:00',6,0,'#8b5cf6'),('CL','Clinic','08:00','12:00',4,0,'#10b981');
INSERT INTO settings(setting_key,setting_value,description) VALUES ('hospital_name','Weeraketiya Divisional Hospital','Active hospital name'),('shortage_alert','1','Enable ward shortage alerts'),('max_night_duties_month','8','Suggested maximum night duties per month'),('late_grace_minutes','10','Attendance grace period'),('backup_frequency','Daily 11:00 PM + before every deployment','Recommended backup schedule'),('backup_retention_days','14','Local backup retention period in days'),('backup_rpo','24 hours','Maximum acceptable data loss window'),('backup_rto','2 hours','Target time to restore the system'),('backup_offsite_location','External drive / secure cloud storage','Where downloaded backup copies should be stored');
-- Default login: admin / Admin@123
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,password,status) VALUES (1,1,1,'admin','System Administrator','admin@wdh.gov.lk','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (2001,1,10,'doctor01','Dr. Lakshan Perera','lakshan.perera@wdh.gov.lk','0719000001','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO doctors(id,user_id,hospital_id,doctor_no,full_name,specialization,phone,email,status) VALUES (1,2001,1,'DR001','Dr. Lakshan Perera','Consultant Physician','0719000001','lakshan.perera@wdh.gov.lk','active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (2002,1,10,'doctor02','Dr. Nuwani Fernando','nuwani.fernando@wdh.gov.lk','0719000002','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO doctors(id,user_id,hospital_id,doctor_no,full_name,specialization,phone,email,status) VALUES (2,2002,1,'DR002','Dr. Nuwani Fernando','Medical Officer - OPD','0719000002','nuwani.fernando@wdh.gov.lk','active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (2003,1,10,'doctor03','Dr. Chamod Silva','chamod.silva@wdh.gov.lk','0719000003','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO doctors(id,user_id,hospital_id,doctor_no,full_name,specialization,phone,email,status) VALUES (3,2003,1,'DR003','Dr. Chamod Silva','Medical Officer - Emergency','0719000003','chamod.silva@wdh.gov.lk','active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (2004,1,10,'doctor04','Dr. Tharindu Jayasinghe','tharindu.jayasinghe@wdh.gov.lk','0719000004','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO doctors(id,user_id,hospital_id,doctor_no,full_name,specialization,phone,email,status) VALUES (4,2004,1,'DR004','Dr. Tharindu Jayasinghe','Medical Officer - Surgery','0719000004','tharindu.jayasinghe@wdh.gov.lk','active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (2005,1,10,'doctor05','Dr. Fathima Rizna','fathima.rizna@wdh.gov.lk','0719000005','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO doctors(id,user_id,hospital_id,doctor_no,full_name,specialization,phone,email,status) VALUES (5,2005,1,'DR005','Dr. Fathima Rizna','Medical Officer - Paediatrics','0719000005','fathima.rizna@wdh.gov.lk','active');
-- Four simple default demo accounts for role testing. Password for all: Admin@123
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (9001,1,4,'sister','Ward Sister Demo','sister@wdh.gov.lk','0776000001','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (51,9001,1,3,'SIS001','Ward Sister Demo','198500001V','Ward Sister','Special Grade','Female','0776000001','sister@wdh.gov.lk','2015-01-01',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (2006,1,10,'doctor','Doctor Demo','doctor@wdh.gov.lk','0719000006','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO doctors(id,user_id,hospital_id,doctor_no,full_name,specialization,phone,email,status) VALUES (6,2006,1,'DR006','Doctor Demo','Medical Officer','0719000006','doctor@wdh.gov.lk','active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1051,1,5,'nurse','Nurse Demo','nurse@wdh.gov.lk','0776000002','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (52,1051,1,1,'NO999','Nurse Demo','199500999V','Nursing Officer','Grade II','Female','0776000002','nurse@wdh.gov.lk','2024-01-01',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1001,1,5,'nurse01','Nurse Ayesha Perera','nurse01@wdh.gov.lk','077500001','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (1,1001,1,1,'NO001','Nurse Ayesha Perera','199000001V','Nursing Officer','Grade III','Female','077500001','nurse01@wdh.gov.lk','2022-01-01',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1002,1,5,'nurse02','Nurse Dilini Fernando','nurse02@wdh.gov.lk','077500002','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (2,1002,1,2,'NO002','Nurse Dilini Fernando','199000002V','Nursing Officer','Grade II','Female','077500002','nurse02@wdh.gov.lk','2022-01-02',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1003,1,5,'nurse03','Nurse Nimali Silva','nurse03@wdh.gov.lk','077500003','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (3,1003,1,3,'NO003','Nurse Nimali Silva','199000003V','Nursing Officer','Grade I','Female','077500003','nurse03@wdh.gov.lk','2022-01-03',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1004,1,5,'nurse04','Nurse Fathima Jayasinghe','nurse04@wdh.gov.lk','077500004','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (4,1004,1,4,'NO004','Nurse Fathima Jayasinghe','199000004V','Nursing Officer','Special Grade','Female','077500004','nurse04@wdh.gov.lk','2022-01-04',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1005,1,5,'nurse05','Nurse Tharushi Wijesinghe','nurse05@wdh.gov.lk','077500005','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (5,1005,1,5,'NO005','Nurse Tharushi Wijesinghe','199000005V','Nursing Officer','Grade III','Female','077500005','nurse05@wdh.gov.lk','2022-01-05',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1006,1,5,'nurse06','Nurse Sewwandi Bandara','nurse06@wdh.gov.lk','077500006','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (6,1006,1,6,'NO006','Nurse Sewwandi Bandara','199000006V','Nursing Officer','Grade II','Female','077500006','nurse06@wdh.gov.lk','2022-01-06',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1007,1,5,'nurse07','Nurse Chamari Gunasekara','nurse07@wdh.gov.lk','077500007','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (7,1007,1,7,'NO007','Nurse Chamari Gunasekara','199000007V','Nursing Officer','Grade I','Female','077500007','nurse07@wdh.gov.lk','2022-01-07',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1008,1,5,'nurse08','Nurse Ishara Ranasinghe','nurse08@wdh.gov.lk','077500008','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (8,1008,1,8,'NO008','Nurse Ishara Ranasinghe','199000008V','Nursing Officer','Special Grade','Female','077500008','nurse08@wdh.gov.lk','2022-01-08',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1009,1,5,'nurse09','Nurse Piumi Ekanayake','nurse09@wdh.gov.lk','077500009','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (9,1009,1,9,'NO009','Nurse Piumi Ekanayake','199000009V','Nursing Officer','Grade III','Female','077500009','nurse09@wdh.gov.lk','2022-01-09',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1010,1,5,'nurse10','Nurse Sanduni Karunaratne','nurse10@wdh.gov.lk','077500010','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (10,1010,1,10,'NO010','Nurse Sanduni Karunaratne','199000010V','Nursing Officer','Grade II','Female','077500010','nurse10@wdh.gov.lk','2022-01-10',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1011,1,5,'nurse11','Nurse Anusha Perera','nurse11@wdh.gov.lk','077500011','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (11,1011,1,1,'NO011','Nurse Anusha Perera','199000011V','Nursing Officer','Grade I','Female','077500011','nurse11@wdh.gov.lk','2022-01-11',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1012,1,5,'nurse12','Nurse Hiruni Fernando','nurse12@wdh.gov.lk','077500012','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (12,1012,1,2,'NO012','Nurse Hiruni Fernando','199000012V','Nursing Officer','Special Grade','Female','077500012','nurse12@wdh.gov.lk','2022-01-12',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1013,1,5,'nurse13','Nurse Shalini Silva','nurse13@wdh.gov.lk','077500013','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (13,1013,1,3,'NO013','Nurse Shalini Silva','199000013V','Nursing Officer','Grade III','Female','077500013','nurse13@wdh.gov.lk','2022-01-13',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1014,1,5,'nurse14','Nurse Kavindi Jayasinghe','nurse14@wdh.gov.lk','077500014','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (14,1014,1,4,'NO014','Nurse Kavindi Jayasinghe','199000014V','Nursing Officer','Grade II','Female','077500014','nurse14@wdh.gov.lk','2022-01-14',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1015,1,5,'nurse15','Nurse Rashmi Wijesinghe','nurse15@wdh.gov.lk','077500015','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (15,1015,1,5,'NO015','Nurse Rashmi Wijesinghe','199000015V','Nursing Officer','Grade I','Female','077500015','nurse15@wdh.gov.lk','2022-01-15',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1016,1,5,'nurse16','Nurse Madusha Bandara','nurse16@wdh.gov.lk','077500016','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (16,1016,1,6,'NO016','Nurse Madusha Bandara','199000016V','Nursing Officer','Special Grade','Female','077500016','nurse16@wdh.gov.lk','2022-01-16',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1017,1,5,'nurse17','Nurse Nadeesha Gunasekara','nurse17@wdh.gov.lk','077500017','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (17,1017,1,7,'NO017','Nurse Nadeesha Gunasekara','199000017V','Nursing Officer','Grade III','Female','077500017','nurse17@wdh.gov.lk','2022-01-17',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1018,1,5,'nurse18','Nurse Sajini Ranasinghe','nurse18@wdh.gov.lk','077500018','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (18,1018,1,8,'NO018','Nurse Sajini Ranasinghe','199000018V','Nursing Officer','Grade II','Female','077500018','nurse18@wdh.gov.lk','2022-01-18',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1019,1,5,'nurse19','Nurse Lakmali Ekanayake','nurse19@wdh.gov.lk','077500019','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (19,1019,1,9,'NO019','Nurse Lakmali Ekanayake','199000019V','Nursing Officer','Grade I','Female','077500019','nurse19@wdh.gov.lk','2022-01-19',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1020,1,5,'nurse20','Nurse Yasoda Karunaratne','nurse20@wdh.gov.lk','077500020','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (20,1020,1,10,'NO020','Nurse Yasoda Karunaratne','199000020V','Nursing Officer','Special Grade','Female','077500020','nurse20@wdh.gov.lk','2022-01-20',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1021,1,5,'nurse21','Nurse Hashini Perera','nurse21@wdh.gov.lk','077500021','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (21,1021,1,1,'NO021','Nurse Hashini Perera','199000021V','Nursing Officer','Grade III','Female','077500021','nurse21@wdh.gov.lk','2022-01-21',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1022,1,5,'nurse22','Nurse Imalka Fernando','nurse22@wdh.gov.lk','077500022','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (22,1022,1,2,'NO022','Nurse Imalka Fernando','199000022V','Nursing Officer','Grade II','Female','077500022','nurse22@wdh.gov.lk','2022-01-22',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1023,1,5,'nurse23','Nurse Sulochana Silva','nurse23@wdh.gov.lk','077500023','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (23,1023,1,3,'NO023','Nurse Sulochana Silva','199000023V','Nursing Officer','Grade I','Female','077500023','nurse23@wdh.gov.lk','2022-01-23',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1024,1,5,'nurse24','Nurse Dinithi Jayasinghe','nurse24@wdh.gov.lk','077500024','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (24,1024,1,4,'NO024','Nurse Dinithi Jayasinghe','199000024V','Nursing Officer','Special Grade','Female','077500024','nurse24@wdh.gov.lk','2022-01-24',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1025,1,5,'nurse25','Nurse Gayani Wijesinghe','nurse25@wdh.gov.lk','077500025','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (25,1025,1,5,'NO025','Nurse Gayani Wijesinghe','199000025V','Nursing Officer','Grade III','Female','077500025','nurse25@wdh.gov.lk','2022-01-25',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1026,1,5,'nurse26','Nurse Ruwani Bandara','nurse26@wdh.gov.lk','077500026','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (26,1026,1,6,'NO026','Nurse Ruwani Bandara','199000026V','Nursing Officer','Grade II','Female','077500026','nurse26@wdh.gov.lk','2022-01-26',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1027,1,5,'nurse27','Nurse Nisansala Gunasekara','nurse27@wdh.gov.lk','077500027','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (27,1027,1,7,'NO027','Nurse Nisansala Gunasekara','199000027V','Nursing Officer','Grade I','Female','077500027','nurse27@wdh.gov.lk','2022-01-27',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1028,1,5,'nurse28','Nurse Kanchana Ranasinghe','nurse28@wdh.gov.lk','077500028','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (28,1028,1,8,'NO028','Nurse Kanchana Ranasinghe','199000028V','Nursing Officer','Special Grade','Female','077500028','nurse28@wdh.gov.lk','2022-01-28',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1029,1,5,'nurse29','Nurse Thilini Ekanayake','nurse29@wdh.gov.lk','077500029','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (29,1029,1,9,'NO029','Nurse Thilini Ekanayake','199000029V','Nursing Officer','Grade III','Female','077500029','nurse29@wdh.gov.lk','2022-01-01',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1030,1,5,'nurse30','Nurse Dulani Karunaratne','nurse30@wdh.gov.lk','077500030','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (30,1030,1,10,'NO030','Nurse Dulani Karunaratne','199000030V','Nursing Officer','Grade II','Female','077500030','nurse30@wdh.gov.lk','2022-01-02',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1031,1,5,'nurse31','Nurse Samadhi Perera','nurse31@wdh.gov.lk','077500031','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (31,1031,1,1,'NO031','Nurse Samadhi Perera','199000031V','Nursing Officer','Grade I','Female','077500031','nurse31@wdh.gov.lk','2022-01-03',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1032,1,5,'nurse32','Nurse Madhavi Fernando','nurse32@wdh.gov.lk','077500032','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (32,1032,1,2,'NO032','Nurse Madhavi Fernando','199000032V','Nursing Officer','Special Grade','Female','077500032','nurse32@wdh.gov.lk','2022-01-04',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1033,1,5,'nurse33','Nurse Pramodi Silva','nurse33@wdh.gov.lk','077500033','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (33,1033,1,3,'NO033','Nurse Pramodi Silva','199000033V','Nursing Officer','Grade III','Female','077500033','nurse33@wdh.gov.lk','2022-01-05',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1034,1,5,'nurse34','Nurse Vihangi Jayasinghe','nurse34@wdh.gov.lk','077500034','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (34,1034,1,4,'NO034','Nurse Vihangi Jayasinghe','199000034V','Nursing Officer','Grade II','Female','077500034','nurse34@wdh.gov.lk','2022-01-06',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1035,1,5,'nurse35','Nurse Sachini Wijesinghe','nurse35@wdh.gov.lk','077500035','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (35,1035,1,5,'NO035','Nurse Sachini Wijesinghe','199000035V','Nursing Officer','Grade I','Female','077500035','nurse35@wdh.gov.lk','2022-01-07',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1036,1,5,'nurse36','Nurse Nethmi Bandara','nurse36@wdh.gov.lk','077500036','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (36,1036,1,6,'NO036','Nurse Nethmi Bandara','199000036V','Nursing Officer','Special Grade','Female','077500036','nurse36@wdh.gov.lk','2022-01-08',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1037,1,5,'nurse37','Nurse Udari Gunasekara','nurse37@wdh.gov.lk','077500037','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (37,1037,1,7,'NO037','Nurse Udari Gunasekara','199000037V','Nursing Officer','Grade III','Female','077500037','nurse37@wdh.gov.lk','2022-01-09',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1038,1,5,'nurse38','Nurse Shashika Ranasinghe','nurse38@wdh.gov.lk','077500038','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (38,1038,1,8,'NO038','Nurse Shashika Ranasinghe','199000038V','Nursing Officer','Grade II','Female','077500038','nurse38@wdh.gov.lk','2022-01-10',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1039,1,5,'nurse39','Nurse Chathurika Ekanayake','nurse39@wdh.gov.lk','077500039','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (39,1039,1,9,'NO039','Nurse Chathurika Ekanayake','199000039V','Nursing Officer','Grade I','Female','077500039','nurse39@wdh.gov.lk','2022-01-11',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1040,1,5,'nurse40','Nurse Dilhani Karunaratne','nurse40@wdh.gov.lk','077500040','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (40,1040,1,10,'NO040','Nurse Dilhani Karunaratne','199000040V','Nursing Officer','Special Grade','Female','077500040','nurse40@wdh.gov.lk','2022-01-12',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1041,1,5,'nurse41','Nurse Manori Perera','nurse41@wdh.gov.lk','077500041','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (41,1041,1,1,'NO041','Nurse Manori Perera','199000041V','Nursing Officer','Grade III','Female','077500041','nurse41@wdh.gov.lk','2022-01-13',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1042,1,5,'nurse42','Nurse Erandi Fernando','nurse42@wdh.gov.lk','077500042','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (42,1042,1,2,'NO042','Nurse Erandi Fernando','199000042V','Nursing Officer','Grade II','Female','077500042','nurse42@wdh.gov.lk','2022-01-14',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1043,1,5,'nurse43','Nurse Kumari Silva','nurse43@wdh.gov.lk','077500043','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (43,1043,1,3,'NO043','Nurse Kumari Silva','199000043V','Nursing Officer','Grade I','Female','077500043','nurse43@wdh.gov.lk','2022-01-15',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1044,1,5,'nurse44','Nurse Menaka Jayasinghe','nurse44@wdh.gov.lk','077500044','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (44,1044,1,4,'NO044','Nurse Menaka Jayasinghe','199000044V','Nursing Officer','Special Grade','Female','077500044','nurse44@wdh.gov.lk','2022-01-16',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1045,1,5,'nurse45','Nurse Roshani Wijesinghe','nurse45@wdh.gov.lk','077500045','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (45,1045,1,5,'NO045','Nurse Roshani Wijesinghe','199000045V','Nursing Officer','Grade III','Female','077500045','nurse45@wdh.gov.lk','2022-01-17',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1046,1,5,'nurse46','Nurse Maheshi Bandara','nurse46@wdh.gov.lk','077500046','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (46,1046,1,6,'NO046','Nurse Maheshi Bandara','199000046V','Nursing Officer','Grade II','Female','077500046','nurse46@wdh.gov.lk','2022-01-18',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1047,1,5,'nurse47','Nurse Subhashini Gunasekara','nurse47@wdh.gov.lk','077500047','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (47,1047,1,7,'NO047','Nurse Subhashini Gunasekara','199000047V','Nursing Officer','Grade I','Female','077500047','nurse47@wdh.gov.lk','2022-01-19',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1048,1,5,'nurse48','Nurse Harshani Ranasinghe','nurse48@wdh.gov.lk','077500048','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (48,1048,1,8,'NO048','Nurse Harshani Ranasinghe','199000048V','Nursing Officer','Special Grade','Female','077500048','nurse48@wdh.gov.lk','2022-01-20',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1049,1,5,'nurse49','Nurse Ama Ekanayake','nurse49@wdh.gov.lk','077500049','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (49,1049,1,9,'NO049','Nurse Ama Ekanayake','199000049V','Nursing Officer','Grade III','Female','077500049','nurse49@wdh.gov.lk','2022-01-21',40,'active');
INSERT INTO users(id,hospital_id,role_id,username,full_name,email,phone,password,status) VALUES (1050,1,5,'nurse50','Nurse Devika Karunaratne','nurse50@wdh.gov.lk','077500050','$2y$10$JmehAjvtWZ4oMF7Elrxm/.UEr2xddTu05o1vqS.9uNKE0VIuthyYu','active');
INSERT INTO nurses(id,user_id,hospital_id,ward_id,employee_no,full_name,nic,designation,grade,gender,phone,email,joined_date,max_hours_week,status) VALUES (50,1050,1,10,'NO050','Nurse Devika Karunaratne','199000050V','Nursing Officer','Grade II','Female','077500050','nurse50@wdh.gov.lk','2022-01-22',40,'active');
INSERT INTO duty_sessions(id,nurse_id,hospital_id,ward_id,session_date,session_name,start_time,end_time,duty_type,status,notes,created_by) VALUES (1,1,1,1,CURDATE(),'Morning','07:00','11:00','General','assigned','Auto-generated duty session for Weeraketiya Divisional Hospital',1);
INSERT INTO duty_sessions(id,nurse_id,hospital_id,ward_id,session_date,session_name,start_time,end_time,duty_type,status,notes,created_by) VALUES (2,2,1,10,CURDATE(),'Afternoon','13:00','17:00','Clinic','assigned','Auto-generated duty session for Weeraketiya Divisional Hospital',1);
INSERT INTO duty_sessions(id,nurse_id,hospital_id,ward_id,session_date,session_name,start_time,end_time,duty_type,status,notes,created_by) VALUES (3,3,1,2,CURDATE(),'Evening','17:00','21:00','Emergency','assigned','Auto-generated duty session for Weeraketiya Divisional Hospital',1);
INSERT INTO duty_sessions(id,nurse_id,hospital_id,ward_id,session_date,session_name,start_time,end_time,duty_type,status,notes,created_by) VALUES (4,4,1,3,CURDATE(),'Night','21:00','07:00','General','assigned','Auto-generated duty session for Weeraketiya Divisional Hospital',1);
INSERT INTO duty_sessions(id,nurse_id,hospital_id,ward_id,session_date,session_name,start_time,end_time,duty_type,status,notes,created_by) VALUES (5,5,1,1,CURDATE(),'Morning','07:00','11:00','General','assigned','Auto-generated duty session for Weeraketiya Divisional Hospital',1);
INSERT INTO duty_sessions(id,nurse_id,hospital_id,ward_id,session_date,session_name,start_time,end_time,duty_type,status,notes,created_by) VALUES (6,6,1,10,CURDATE(),'Afternoon','13:00','17:00','Clinic','assigned','Auto-generated duty session for Weeraketiya Divisional Hospital',1);
INSERT INTO duty_sessions(id,nurse_id,hospital_id,ward_id,session_date,session_name,start_time,end_time,duty_type,status,notes,created_by) VALUES (7,7,1,2,CURDATE(),'Evening','17:00','21:00','Emergency','assigned','Auto-generated duty session for Weeraketiya Divisional Hospital',1);
INSERT INTO duty_sessions(id,nurse_id,hospital_id,ward_id,session_date,session_name,start_time,end_time,duty_type,status,notes,created_by) VALUES (8,8,1,3,CURDATE(),'Night','21:00','07:00','General','assigned','Auto-generated duty session for Weeraketiya Divisional Hospital',1);
INSERT INTO duty_sessions(id,nurse_id,hospital_id,ward_id,session_date,session_name,start_time,end_time,duty_type,status,notes,created_by) VALUES (9,9,1,1,CURDATE(),'Morning','07:00','11:00','General','assigned','Auto-generated duty session for Weeraketiya Divisional Hospital',1);
INSERT INTO duty_sessions(id,nurse_id,hospital_id,ward_id,session_date,session_name,start_time,end_time,duty_type,status,notes,created_by) VALUES (10,10,1,10,CURDATE(),'Afternoon','13:00','17:00','Clinic','assigned','Auto-generated duty session for Weeraketiya Divisional Hospital',1);
INSERT INTO duty_sessions(id,nurse_id,hospital_id,ward_id,session_date,session_name,start_time,end_time,duty_type,status,notes,created_by) VALUES (11,1,1,6,CURDATE(),'Evening','17:00','21:00','General','assigned','Second same-day session without time overlap',1);
INSERT INTO duty_sessions(id,nurse_id,hospital_id,ward_id,session_date,session_name,start_time,end_time,duty_type,status,notes,created_by) VALUES (12,2,1,7,CURDATE(),'Evening','17:00','21:00','General','assigned','Second same-day session without time overlap',1);
INSERT INTO duty_sessions(id,nurse_id,hospital_id,ward_id,session_date,session_name,start_time,end_time,duty_type,status,notes,created_by) VALUES (13,3,1,8,CURDATE(),'Evening','17:00','21:00','General','assigned','Second same-day session without time overlap',1);
INSERT INTO duty_sessions(id,nurse_id,hospital_id,ward_id,session_date,session_name,start_time,end_time,duty_type,status,notes,created_by) VALUES (14,4,1,9,CURDATE(),'Evening','17:00','21:00','General','assigned','Second same-day session without time overlap',1);
INSERT INTO duty_sessions(id,nurse_id,hospital_id,ward_id,session_date,session_name,start_time,end_time,duty_type,status,notes,created_by) VALUES (15,5,1,10,CURDATE(),'Evening','17:00','21:00','General','assigned','Second same-day session without time overlap',1);


-- Research integration migration for Sri Lanka Nursing Officers Real-Time Duty Roster and Attendance Marking System
USE nursing_duty_management;

INSERT IGNORE INTO permissions(code,description) VALUES
('research.view','View research compliance mapping'),
('attendance.exception','Manage attendance exceptions'),
('qr.scan','Use QR attendance scanner'),
('backup.manage','Manage system backups');

INSERT IGNORE INTO role_permissions SELECT 1,id FROM permissions WHERE code IN ('research.view','attendance.exception','qr.scan');
INSERT IGNORE INTO role_permissions SELECT r.id,p.id FROM roles r JOIN permissions p WHERE r.name IN ('Hospital Admin') AND p.code IN ('backup.manage');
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
