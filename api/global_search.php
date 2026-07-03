<?php
require __DIR__.'/../includes/auth.php';
require_login();
header('Content-Type: application/json');
$q = trim($_GET['q'] ?? '');
$results = [];
if (mb_strlen($q) >= 2) {
  $like = "%$q%";
  $nurseScope = nurse_self_scope();
  $ownNurseId = current_nurse_id();

  if (can('nurses.view')) {
    $s=db()->prepare("SELECT id, full_name title, CONCAT('Employee: ',employee_no,' · ',COALESCE(phone,'')) subtitle FROM nurses WHERE full_name LIKE ? OR employee_no LIKE ? OR nic LIKE ? LIMIT 6");
    $s->execute([$like,$like,$like]); foreach($s as $r) $results[]=['type'=>'Nurse','title'=>$r['title'],'subtitle'=>$r['subtitle'],'url'=>BASE_URL.'/nurses.php?edit='.$r['id']];
  }
  if (can('wards.view')) {
    $s=db()->prepare("SELECT id, name title, CONCAT('Ward code: ',code) subtitle FROM wards WHERE name LIKE ? OR code LIKE ? LIMIT 6");
    $s->execute([$like,$like]); foreach($s as $r) $results[]=['type'=>'Ward','title'=>$r['title'],'subtitle'=>$r['subtitle'],'url'=>BASE_URL.'/wards.php?edit='.$r['id']];
  }
  if (can('hospitals.view')) {
    $s=db()->prepare("SELECT id, name title, CONCAT(district,' · ',province) subtitle FROM hospitals WHERE name LIKE ? OR code LIKE ? OR district LIKE ? LIMIT 6");
    $s->execute([$like,$like,$like]); foreach($s as $r) $results[]=['type'=>'Hospital','title'=>$r['title'],'subtitle'=>$r['subtitle'],'url'=>BASE_URL.'/hospitals.php?edit='.$r['id']];
  }
  if (can('doctors.view')) {
    $s=db()->prepare("SELECT id, full_name title, CONCAT('Doctor: ',doctor_no,' · ',COALESCE(specialization,'')) subtitle FROM doctors WHERE full_name LIKE ? OR doctor_no LIKE ? OR specialization LIKE ? LIMIT 6");
    $s->execute([$like,$like,$like]); foreach($s as $r) $results[]=['type'=>'Doctor','title'=>$r['title'],'subtitle'=>$r['subtitle'],'url'=>BASE_URL.'/doctors.php'];
  }
  if (can('roster.view')) {
    $sql="SELECT d.id,n.full_name title, CONCAT(d.session_date,' · ',w.name,' · ',d.session_name,' · ',d.start_time,'-',d.end_time) subtitle FROM duty_sessions d JOIN nurses n ON n.id=d.nurse_id JOIN wards w ON w.id=d.ward_id WHERE (n.full_name LIKE ? OR w.name LIKE ? OR d.session_date LIKE ? OR d.session_name LIKE ?)";
    $params=[$like,$like,$like,$like];
    if($nurseScope){ $sql.=' AND d.nurse_id=?'; $params[]=$ownNurseId ?? 0; }
    $sql.=' LIMIT 6';
    $s=db()->prepare($sql);
    $s->execute($params); foreach($s as $r) $results[]=['type'=>'Duty Session','title'=>$r['title'],'subtitle'=>$r['subtitle'],'url'=>BASE_URL.'/roster.php'];
  }
}
echo json_encode(['ok'=>true,'results'=>array_slice($results,0,12)]);
