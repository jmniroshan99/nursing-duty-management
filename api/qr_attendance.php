<?php
require __DIR__ . '/../includes/auth.php';
require_login();
require_permission('attendance.manage');
header('Content-Type: application/json');
try {
    $input = json_decode(file_get_contents('php://input'), true) ?: [];
    $raw = trim((string)($input['qr_value'] ?? ''));
    $eventType = ($input['event_type'] ?? 'check_in') === 'check_out' ? 'check_out' : 'check_in';
    $employeeNo = $raw;
    if (str_starts_with($raw, '{')) {
        $payload = json_decode($raw, true);
        $employeeNo = trim((string)($payload['employee_no'] ?? $payload['nurse_id'] ?? ''));
    }
    if ($employeeNo === '') throw new RuntimeException('Invalid QR value.');
    $stmt = db()->prepare('SELECT n.*, w.name ward_name FROM nurses n LEFT JOIN wards w ON w.id=n.ward_id WHERE n.employee_no=? AND n.status="active" LIMIT 1');
    $stmt->execute([$employeeNo]);
    $nurse = $stmt->fetch();
    if (!$nurse) throw new RuntimeException('Active nurse not found for QR: '.$employeeNo);
    $now = date('Y-m-d H:i:s'); $today = date('Y-m-d');
    $sessionStmt = db()->prepare('SELECT * FROM duty_sessions WHERE nurse_id=? AND session_date=CURDATE() AND status IN ("assigned","in_progress") ORDER BY ABS(TIME_TO_SEC(TIMEDIFF(start_time, CURTIME()))) LIMIT 1');
    $sessionStmt->execute([$nurse['id']]); $session = $sessionStmt->fetch();
    if (table_exists('attendance_events')) {
        $ev = db()->prepare('INSERT INTO attendance_events (nurse_id,hospital_id,ward_id,session_id,event_time,event_type,source_mode,device_code,offline_flag,confidence_score,created_by) VALUES (?,?,?,?,?,?,?,?,?,?,?)');
        $ev->execute([$nurse['id'],$nurse['hospital_id'],$session['ward_id'] ?? $nurse['ward_id'],$session['id'] ?? null,$now,$eventType,'qr','QR-KIOSK-01',0,95,$_SESSION['user_id'] ?? null]);
    }
    $existing = db()->prepare('SELECT id FROM attendance WHERE nurse_id=? AND attendance_date=? LIMIT 1');
    $existing->execute([$nurse['id'],$today]); $row = $existing->fetch();
    if ($row) {
        if ($eventType === 'check_out') {
            $up = db()->prepare('UPDATE attendance SET check_out=?, status="present", marked_by=?, remarks=? WHERE id=?');
            $up->execute([$now,$_SESSION['user_id'] ?? null,'QR supervised checkout',$row['id']]);
        } else {
            $up = db()->prepare('UPDATE attendance SET check_in=COALESCE(check_in,?), status="present", marked_by=?, remarks=? WHERE id=?');
            $up->execute([$now,$_SESSION['user_id'] ?? null,'QR supervised checkin',$row['id']]);
        }
    } else {
        $ins = db()->prepare('INSERT INTO attendance (nurse_id,attendance_date,check_in,status,remarks,marked_by) VALUES (?,?,?,?,?,?)');
        $ins->execute([$nurse['id'],$today,$eventType==='check_in'?$now:null,'present','QR supervised attendance',$_SESSION['user_id'] ?? null]);
    }
    audit('qr_attendance',$eventType,(int)$nurse['id'],'QR attendance marked for '.$employeeNo);
    echo json_encode(['ok'=>true,'message'=>'Attendance marked: '.$nurse['full_name'].' - '.$eventType.' - '.$now]);
} catch (Throwable $e) { http_response_code(400); echo json_encode(['ok'=>false,'message'=>$e->getMessage()]); }
