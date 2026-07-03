<?php
require __DIR__.'/../includes/auth.php';
require_login();
require_permission('dashboard.view');
header('Content-Type: application/json');
try {
  $nurseScope = nurse_self_scope();
  $ownNurseId = current_nurse_id();
  if($nurseScope){
    $dutyStmt=db()->prepare("SELECT COUNT(*) FROM duty_sessions WHERE nurse_id=? AND session_date=CURDATE() AND status IN ('assigned','in_progress')");
    $dutyStmt->execute([$ownNurseId ?? 0]);
    $leaveStmt=db()->prepare("SELECT COUNT(*) FROM leave_requests WHERE nurse_id=? AND status='pending'");
    $leaveStmt->execute([$ownNurseId ?? 0]);
    $changeStmt=db()->prepare("SELECT COUNT(*) FROM shift_change_requests WHERE nurse_id=? AND status='pending'");
    $changeStmt->execute([$ownNurseId ?? 0]);
    $data = [
      'active_nurses'=>$ownNurseId ? 1 : 0,
      'today_duties'=>(int)$dutyStmt->fetchColumn(),
      'active_doctors'=>(int)db()->query("SELECT COUNT(*) FROM doctors WHERE status='active'")->fetchColumn(),
      'pending_leave'=>(int)$leaveStmt->fetchColumn(),
      'pending_changes'=>(int)$changeStmt->fetchColumn(),
      'updated_at'=>date('H:i:s')
    ];
  } else {
    $data = [
      'active_nurses'=>(int)db()->query("SELECT COUNT(*) FROM nurses WHERE status='active'")->fetchColumn(),
      'today_duties'=>(int)db()->query("SELECT COUNT(*) FROM duty_sessions WHERE session_date=CURDATE() AND status IN ('assigned','in_progress')")->fetchColumn(),
      'active_doctors'=>(int)db()->query("SELECT COUNT(*) FROM doctors WHERE status='active'")->fetchColumn(),
      'pending_leave'=>(int)db()->query("SELECT COUNT(*) FROM leave_requests WHERE status='pending'")->fetchColumn(),
      'pending_changes'=>(int)db()->query("SELECT COUNT(*) FROM shift_change_requests WHERE status='pending'")->fetchColumn(),
      'updated_at'=>date('H:i:s')
    ];
  }
  $stmt = db()->prepare("SELECT COUNT(*) FROM notifications WHERE user_id=? AND is_read=0");
  $stmt->execute([$_SESSION['user_id']]);
  $data['unread_notifications']=(int)$stmt->fetchColumn();
  echo json_encode(['ok'=>true,'data'=>$data]);
} catch(Throwable $e) { http_response_code(500); echo json_encode(['ok'=>false,'message'=>'Unable to load statistics']); }
