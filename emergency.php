<?php
require __DIR__.'/includes/auth.php';
require_login();
require_permission('emergency.view');
$pageTitle='Emergency Duty';

$nurseScope = nurse_self_scope();
$ownNurseId = current_nurse_id();

if($_SERVER['REQUEST_METHOD']==='POST'){
    require_permission('emergency.manage');
    verify_csrf();
    $n=(int)post('nurse_id');
    $date=post('duty_date');
    $q=db()->prepare("SELECT COUNT(*) FROM leave_requests WHERE nurse_id=? AND status='approved' AND ? BETWEEN start_date AND end_date");
    $q->execute([$n,$date]);
    if($q->fetchColumn()){flash('error','Nurse is on approved leave.');redirect('emergency.php');}
    db()->prepare('INSERT INTO emergency_duties(hospital_id,ward_id,nurse_id,shift_id,duty_date,reason,assigned_by) VALUES(?,?,?,?,?,?,?)')->execute([(int)post('hospital_id'),(int)post('ward_id'),$n,(int)post('shift_id'),$date,post('reason'),$_SESSION['user_id']]);
    audit('allocate emergency duty','emergency_duty',(int)db()->lastInsertId());
    flash('success','Emergency duty allocated.');
    redirect('emergency.php');
}

$sql='SELECT e.*,h.name hospital,w.name ward,n.full_name,s.name shift FROM emergency_duties e JOIN hospitals h ON h.id=e.hospital_id JOIN wards w ON w.id=e.ward_id JOIN nurses n ON n.id=e.nurse_id JOIN shifts s ON s.id=e.shift_id';
$params=[];
if($nurseScope){
    if(!$ownNurseId){ flash('error','No nurse profile is connected to your account.'); }
    $sql.=' WHERE e.nurse_id=?';
    $params[]=$ownNurseId ?? 0;
}
$sql.=' ORDER BY e.duty_date DESC';
$q=db()->prepare($sql);
$q->execute($params);
$rows=$q->fetchAll();
$h=options('hospitals');
$w=options('wards');
$n=options('nurses','full_name');
$s=options('shifts');
require __DIR__.'/includes/header.php';
?>
<?php if(can('emergency.manage')):?><div class="card"><h2>Allocate emergency duty</h2><form method="post" class="form-grid"><?=csrf_field()?><?php foreach([['hospital_id','Hospital',$h],['ward_id','Ward',$w],['nurse_id','Available nurse',$n],['shift_id','Shift',$s]] as [$k,$l,$os]):?><div class="form-group"><label><?=$l?></label><select name="<?=$k?>"><?php foreach($os as $o):?><option value="<?=$o['id']?>"><?=e($o['label'])?></option><?php endforeach;?></select></div><?php endforeach;?><div class="form-group"><label>Date</label><input type="date" name="duty_date" required></div><div class="form-group"><label>Reason</label><input name="reason" required></div><button class="btn">Allocate duty</button></form></div><?php endif;?><div class="card"><h2><?= $nurseScope ? 'My emergency allocations' : 'Emergency allocations' ?></h2><div class="table-wrap"><table><tr><th>Date</th><th>Hospital / Ward</th><th>Nurse</th><th>Shift</th><th>Reason</th><th>Status</th></tr><?php foreach($rows as $r):?><tr><td><?=e($r['duty_date'])?></td><td><?=e($r['hospital'])?> / <?=e($r['ward'])?></td><td><?=e($r['full_name'])?></td><td><?=e($r['shift'])?></td><td><?=e($r['reason'])?></td><td><span class="badge"><?=e($r['status'])?></span></td></tr><?php endforeach;?><?php if(!$rows):?><tr><td colspan="6" class="muted">No emergency duties found.</td></tr><?php endif;?></table></div></div><?php require __DIR__.'/includes/footer.php';?>
