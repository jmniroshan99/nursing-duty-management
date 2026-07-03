<?php
require __DIR__.'/includes/auth.php';
require_login();
require_permission('attendance.view');
$pageTitle='Attendance';

$nurseScope = nurse_self_scope();
$ownNurseId = current_nurse_id();

if($_SERVER['REQUEST_METHOD']==='POST'){
    require_permission('attendance.manage');
    verify_csrf();
    $n=(int)post('nurse_id');
    $date=post('attendance_date');
    $in=post('check_in')?:null;
    $out=post('check_out')?:null;
    $late=0;
    $ot=0;
    $roster=null;
    $q=db()->prepare('SELECT d.id,s.start_time,s.end_time FROM duty_rosters d JOIN shifts s ON s.id=d.shift_id WHERE d.nurse_id=? AND d.duty_date=?');
    $q->execute([$n,$date]);
    if($r=$q->fetch()){
        $roster=$r['id'];
        if($in)$late=max(0,(int)((strtotime($in)-strtotime($date.' '.$r['start_time']))/60));
        if($out)$ot=max(0,(int)((strtotime($out)-strtotime($date.' '.$r['end_time']))/60));
    }
    $status=post('status');
    if($late>10&&$status==='present')$status='late';
    db()->prepare('INSERT INTO attendance(nurse_id,roster_id,attendance_date,check_in,check_out,status,late_minutes,overtime_minutes,remarks,marked_by) VALUES(?,?,?,?,?,?,?,?,?,?) ON DUPLICATE KEY UPDATE check_in=VALUES(check_in),check_out=VALUES(check_out),status=VALUES(status),late_minutes=VALUES(late_minutes),overtime_minutes=VALUES(overtime_minutes),remarks=VALUES(remarks),marked_by=VALUES(marked_by)')->execute([$n,$roster,$date,$in,$out,$status,$late,$ot,post('remarks'),$_SESSION['user_id']]);
    audit('mark attendance','attendance',null,$date);
    flash('success','Attendance recorded.');
    redirect('attendance.php');
}

$date=$_GET['date']??date('Y-m-d');
$sql='SELECT a.*,n.full_name,n.employee_no FROM attendance a JOIN nurses n ON n.id=a.nurse_id WHERE a.attendance_date=?';
$params=[$date];
if($nurseScope){
    if(!$ownNurseId){ flash('error','No nurse profile is connected to your account.'); }
    $sql.=' AND n.id=?';
    $params[]=$ownNurseId ?? 0;
}
$sql.=' ORDER BY n.full_name';
$q=db()->prepare($sql);
$q->execute($params);
$rows=$q->fetchAll();
$nurses=options('nurses','full_name');
require __DIR__.'/includes/header.php';
?>
<?php if(can('attendance.manage')):?><div class="card"><h2>Check-in / check-out</h2><form method="post" class="form-grid"><?=csrf_field()?><div class="form-group"><label>Nurse</label><select name="nurse_id"><?php foreach($nurses as $o):?><option value="<?=$o['id']?>"><?=e($o['label'])?></option><?php endforeach;?></select></div><div class="form-group"><label>Date</label><input type="date" name="attendance_date" value="<?=date('Y-m-d')?>"></div><div class="form-group"><label>Check in</label><input type="datetime-local" name="check_in"></div><div class="form-group"><label>Check out</label><input type="datetime-local" name="check_out"></div><div class="form-group"><label>Status</label><select name="status"><option>present</option><option>absent</option><option>leave</option></select></div><div class="form-group"><label>Remarks</label><input name="remarks"></div><div><button class="btn">Save attendance</button></div></form></div><?php endif;?><div class="card"><h2><?= $nurseScope ? 'My attendance' : 'Daily attendance' ?></h2><form class="filters"><input type="date" name="date" value="<?=e($date)?>"><button class="btn">View</button></form><div class="table-wrap"><table><tr><th>Nurse</th><th>Check in</th><th>Check out</th><th>Status</th><th>Late</th><th>Overtime</th></tr><?php foreach($rows as $r):?><tr><td><?=e($r['full_name'])?></td><td><?=e($r['check_in']??'—')?></td><td><?=e($r['check_out']??'—')?></td><td><span class="badge <?=e($r['status'])?>"><?=e($r['status'])?></span></td><td><?=$r['late_minutes']?> min</td><td><?=$r['overtime_minutes']?> min</td></tr><?php endforeach;?><?php if(!$rows):?><tr><td colspan="6" class="muted">No attendance records found.</td></tr><?php endif;?></table></div></div><?php require __DIR__.'/includes/footer.php';?>
