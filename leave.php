<?php
require __DIR__.'/includes/auth.php';
require_login();
require_permission('leave.view');
$pageTitle='Leave Management';

$nurseScope = nurse_self_scope();
$ownNurseId = current_nurse_id();

if($_SERVER['REQUEST_METHOD']==='POST'){
    verify_csrf();
    $action=post('action');
    if($action==='request'){
        require_permission('leave.request');
        $start=post('start_date');
        $end=post('end_date');
        if(!valid_date($start)||!valid_date($end)||$end<$start){flash('error','Enter a valid leave period.');redirect('leave.php');}
        $requestNurseId = $nurseScope ? ($ownNurseId ?? 0) : (int)post('nurse_id');
        if(!$requestNurseId){flash('error','No nurse profile is connected to your account.');redirect('leave.php');}
        db()->prepare('INSERT INTO leave_requests(nurse_id,leave_type,start_date,end_date,reason) VALUES(?,?,?,?,?)')->execute([$requestNurseId,post('leave_type'),$start,$end,post('reason')]);
        $id=(int)db()->lastInsertId();
        audit('request leave','leave_request',$id);
        flash('success','Leave request submitted.');
    }elseif(in_array($action,['approved','rejected'],true)){
        require_permission('leave.approve');
        $id=(int)post('id');
        db()->prepare('UPDATE leave_requests SET status=?,reviewed_by=?,reviewed_at=NOW(),review_note=? WHERE id=? AND status="pending"')->execute([$action,$_SESSION['user_id'],post('review_note'),$id]);
        audit($action.' leave','leave_request',$id);
        flash('success','Leave request updated.');
    }
    redirect('leave.php');
}

$sql='SELECT l.*,n.full_name,n.employee_no,u.full_name reviewer FROM leave_requests l JOIN nurses n ON n.id=l.nurse_id LEFT JOIN users u ON u.id=l.reviewed_by';
$params=[];
if($nurseScope){
    if(!$ownNurseId){ flash('error','No nurse profile is connected to your account.'); }
    $sql.=' WHERE l.nurse_id=?';
    $params[]=$ownNurseId ?? 0;
}
$sql.=' ORDER BY l.created_at DESC';
$q=db()->prepare($sql);
$q->execute($params);
$rows=$q->fetchAll();

if($nurseScope && $ownNurseId){
    $stmt=db()->prepare('SELECT id, full_name AS label FROM nurses WHERE id=?');
    $stmt->execute([$ownNurseId]);
    $nurses=$stmt->fetchAll();
}else{
    $nurses=options('nurses','full_name');
}
require __DIR__.'/includes/header.php';
?>
<?php if(can('leave.request')):?><div class="card"><h2>Request leave</h2><form method="post" class="form-grid"><?=csrf_field()?><input type="hidden" name="action" value="request"><div class="form-group"><label>Nurse</label><?php if($nurseScope): ?><input type="hidden" name="nurse_id" value="<?=e((string)($ownNurseId ?? ''))?>"><input value="<?=e($nurses[0]['label'] ?? 'My profile')?>" readonly><?php else: ?><select name="nurse_id" required><?php foreach($nurses as $o):?><option value="<?=$o['id']?>"><?=e($o['label'])?></option><?php endforeach;?></select><?php endif; ?></div><div class="form-group"><label>Leave type</label><select name="leave_type"><option>Annual</option><option>Casual</option><option>Medical</option><option>Maternity</option><option>No-pay</option></select></div><div class="form-group"><label>Start</label><input type="date" name="start_date" required></div><div class="form-group"><label>End</label><input type="date" name="end_date" required></div><div class="form-group full"><label>Reason</label><textarea name="reason" required></textarea></div><div><button class="btn">Submit request</button></div></form></div><?php endif;?><div class="card"><h2><?= $nurseScope ? 'My leave requests' : 'Leave requests' ?></h2><div class="table-wrap"><table><tr><th>Nurse</th><th>Type</th><th>Period</th><th>Reason</th><th>Status</th><th>Review</th></tr><?php foreach($rows as $r):?><tr><td><?=e($r['full_name'])?><small class="muted"><?=e($r['employee_no'])?></small></td><td><?=e($r['leave_type'])?></td><td><?=e($r['start_date'])?> → <?=e($r['end_date'])?></td><td><?=e($r['reason'])?></td><td><span class="badge <?=e($r['status'])?>"><?=e($r['status'])?></span></td><td><?php if($r['status']==='pending'&&can('leave.approve')):?><form method="post" class="actions"><?=csrf_field()?><input type="hidden" name="id" value="<?=$r['id']?>"><input name="review_note" placeholder="Note"><button class="btn small" name="action" value="approved">Approve</button><button class="btn danger small" name="action" value="rejected">Reject</button></form><?php else:?><?=e($r['reviewer']??'—')?><?php endif;?></td></tr><?php endforeach;?><?php if(!$rows):?><tr><td colspan="6" class="muted">No leave requests found.</td></tr><?php endif;?></table></div></div><?php require __DIR__.'/includes/footer.php';?>
