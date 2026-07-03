<?php
require __DIR__.'/includes/auth.php';
require_login();
require_permission('roster.view');
$pageTitle='Duty Roster';

$nurseScope = nurse_self_scope();
$ownNurseId = current_nurse_id();

if($_SERVER['REQUEST_METHOD']==='POST'){
    require_permission('roster.manage');
    verify_csrf();
    $n=(int)post('nurse_id');
    $date=post('duty_date');
    $ward=(int)post('ward_id');
    $shift=(int)post('shift_id');
    if(!valid_date($date)){flash('error','Invalid date.');redirect('roster.php');}
    $q=db()->prepare("SELECT COUNT(*) FROM leave_requests WHERE nurse_id=? AND status='approved' AND ? BETWEEN start_date AND end_date");
    $q->execute([$n,$date]);
    if($q->fetchColumn()){flash('error','Assignment blocked: nurse is on approved leave.');redirect('roster.php');}
    $q=db()->prepare('SELECT COUNT(*) FROM duty_rosters WHERE nurse_id=? AND duty_date=?');
    $q->execute([$n,$date]);
    if($q->fetchColumn()){flash('error','Assignment blocked: nurse already has a duty on this date.');redirect('roster.php');}
    $q=db()->prepare('SELECT hospital_id,user_id,full_name FROM nurses WHERE id=? AND status="active"');
    $q->execute([$n]);
    $nurse=$q->fetch();
    if(!$nurse){flash('error','Nurse is not available.');redirect('roster.php');}
    db()->prepare('INSERT INTO duty_rosters(nurse_id,hospital_id,ward_id,shift_id,duty_date,notes,assigned_by) VALUES(?,?,?,?,?,?,?)')->execute([$n,$nurse['hospital_id'],$ward,$shift,$date,post('notes'),$_SESSION['user_id']]);
    $id=(int)db()->lastInsertId();
    audit('assign duty','duty_roster',$id,$nurse['full_name'].' on '.$date);
    if($nurse['user_id'])notify((int)$nurse['user_id'],'New duty assigned','You have been assigned duty on '.$date);
    flash('success','Duty assigned successfully.');
    redirect('roster.php');
}

$from=$_GET['from']??date('Y-m-01');
$to=$_GET['to']??date('Y-m-t');
$wardFilter=(int)($_GET['ward_id']??0);
$sql="SELECT d.*,n.full_name,n.employee_no,w.name ward,s.name shift,s.color FROM duty_rosters d JOIN nurses n ON n.id=d.nurse_id JOIN wards w ON w.id=d.ward_id JOIN shifts s ON s.id=d.shift_id WHERE d.duty_date BETWEEN ? AND ?";
$v=[$from,$to];
if($wardFilter){$sql.=' AND d.ward_id=?';$v[]=$wardFilter;}
if($nurseScope){
    if(!$ownNurseId){ flash('error','No nurse profile is connected to your account.'); }
    $sql.=' AND d.nurse_id=?';
    $v[]=$ownNurseId ?? 0;
}
$sql.=' ORDER BY d.duty_date,s.start_time,w.name,n.full_name';
$q=db()->prepare($sql);
$q->execute($v);
$rows=$q->fetchAll();
$nurses=options('nurses','full_name');
$wards=options('wards');
$shifts=options('shifts');
require __DIR__.'/includes/header.php';
?>
<?php if(can('roster.manage')):?><div class="card"><h2>Assign shift</h2><form method="post" class="form-grid"><?=csrf_field()?><div class="form-group"><label>Nurse</label><select name="nurse_id" required><?php foreach($nurses as $o):?><option value="<?=$o['id']?>"><?=e($o['label'])?></option><?php endforeach;?></select></div><div class="form-group"><label>Ward</label><select name="ward_id" required><?php foreach($wards as $o):?><option value="<?=$o['id']?>"><?=e($o['label'])?></option><?php endforeach;?></select></div><div class="form-group"><label>Date</label><input type="date" name="duty_date" value="<?=date('Y-m-d')?>" required></div><div class="form-group"><label>Shift</label><select name="shift_id" required><?php foreach($shifts as $o):?><option value="<?=$o['id']?>"><?=e($o['label'])?></option><?php endforeach;?></select></div><div class="form-group full"><label>Notes</label><input name="notes"></div><div><button class="btn">Assign duty</button></div></form></div><?php endif;?><div class="card"><h2><?= $nurseScope ? 'My roster' : 'Roster view' ?></h2><form class="filters"><input type="date" name="from" value="<?=e($from)?>"><input type="date" name="to" value="<?=e($to)?>"><select name="ward_id"><option value="">All wards</option><?php foreach($wards as $o):?><option value="<?=$o['id']?>" <?=$wardFilter==$o['id']?'selected':''?>><?=e($o['label'])?></option><?php endforeach;?></select><button class="btn">Filter</button></form><div class="table-wrap"><table><tr><th>Date</th><th>Nurse</th><th>Employee No.</th><th>Ward</th><th>Shift</th><th>Status</th></tr><?php foreach($rows as $r):?><tr><td><?=e($r['duty_date'])?></td><td><?=e($r['full_name'])?></td><td><?=e($r['employee_no'])?></td><td><?=e($r['ward'])?></td><td><span class="badge" style="border-left:4px solid <?=e($r['color'])?>"><?=e($r['shift'])?></span></td><td><?=e($r['status'])?></td></tr><?php endforeach;?><?php if(!$rows):?><tr><td colspan="6" class="muted">No duties found for this period.</td></tr><?php endif;?></table></div></div><?php require __DIR__.'/includes/footer.php';?>
