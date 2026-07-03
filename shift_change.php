<?php
require __DIR__.'/includes/auth.php';
require_login();
require_permission('shift_change.view');
$pageTitle='Shift Change Requests';

$nurseScope = nurse_self_scope();
$ownNurseId = current_nurse_id();

if($_SERVER['REQUEST_METHOD']==='POST'){
    verify_csrf();
    $a=post('action');
    if($a==='request'){
        require_permission('shift_change.request');
        $rosterId=(int)post('roster_id');
        $requestNurseId = $nurseScope ? ($ownNurseId ?? 0) : (int)post('nurse_id');
        if(!$requestNurseId){flash('error','No nurse profile is connected to your account.');redirect('shift_change.php');}
        if($nurseScope){
            $check=db()->prepare('SELECT COUNT(*) FROM duty_rosters WHERE id=? AND nurse_id=?');
            $check->execute([$rosterId,$requestNurseId]);
            if(!$check->fetchColumn()){flash('error','You can request changes only for your own duties.');redirect('shift_change.php');}
        }
        db()->prepare('INSERT INTO shift_change_requests(roster_id,nurse_id,requested_shift_id,swap_nurse_id,reason) VALUES(?,?,?,?,?)')->execute([$rosterId,$requestNurseId,(int)post('requested_shift_id'),post('swap_nurse_id')?(int)post('swap_nurse_id'):null,post('reason')]);
        audit('request shift change','shift_change',(int)db()->lastInsertId());
        flash('success','Shift change request submitted.');
    }else{
        require_permission('shift_change.approve');
        $id=(int)post('id');
        $status=in_array($a,['approved','rejected'],true)?$a:'rejected';
        db()->beginTransaction();
        try{
            if($status==='approved'){
                $q=db()->prepare('SELECT roster_id,requested_shift_id FROM shift_change_requests WHERE id=? AND status="pending" FOR UPDATE');
                $q->execute([$id]);
                $x=$q->fetch();
                if($x)db()->prepare('UPDATE duty_rosters SET shift_id=? WHERE id=?')->execute([$x['requested_shift_id'],$x['roster_id']]);
            }
            db()->prepare('UPDATE shift_change_requests SET status=?,reviewed_by=?,reviewed_at=NOW() WHERE id=?')->execute([$status,$_SESSION['user_id'],$id]);
            db()->commit();
            audit($status.' shift change','shift_change',$id);
            flash('success','Shift change request updated.');
        }catch(Throwable $e){db()->rollBack();throw $e;}
    }
    redirect('shift_change.php');
}

$sql='SELECT c.*,n.full_name,s.name requested_shift,d.duty_date,os.name old_shift FROM shift_change_requests c JOIN nurses n ON n.id=c.nurse_id JOIN duty_rosters d ON d.id=c.roster_id JOIN shifts os ON os.id=d.shift_id LEFT JOIN shifts s ON s.id=c.requested_shift_id';
$params=[];
if($nurseScope){
    if(!$ownNurseId){ flash('error','No nurse profile is connected to your account.'); }
    $sql.=' WHERE c.nurse_id=?';
    $params[]=$ownNurseId ?? 0;
}
$sql.=' ORDER BY c.created_at DESC';
$q=db()->prepare($sql);
$q->execute($params);
$rows=$q->fetchAll();

$rosterSql="SELECT d.id,CONCAT(n.full_name,' · ',d.duty_date,' · ',s.name) label,n.id nurse_id FROM duty_rosters d JOIN nurses n ON n.id=d.nurse_id JOIN shifts s ON s.id=d.shift_id WHERE d.duty_date>=CURDATE()";
$rosterParams=[];
if($nurseScope){$rosterSql.=' AND d.nurse_id=?';$rosterParams[]=$ownNurseId ?? 0;}
$rosterSql.=' ORDER BY d.duty_date';
$rq=db()->prepare($rosterSql);
$rq->execute($rosterParams);
$rosters=$rq->fetchAll();
$shifts=options('shifts');
require __DIR__.'/includes/header.php';
?>
<?php if(can('shift_change.request')):?><div class="card"><h2>Request a change</h2><?php if(!$rosters): ?><p class="muted">No upcoming duties available for shift-change requests.</p><?php else: ?><form method="post" class="form-grid"><?=csrf_field()?><input type="hidden" name="action" value="request"><div class="form-group"><label>Current duty</label><select name="roster_id" id="roster" required><?php foreach($rosters as $o):?><option value="<?=$o['id']?>" data-nurse="<?=$o['nurse_id']?>"><?=e($o['label'])?></option><?php endforeach;?></select><input type="hidden" name="nurse_id" id="changeNurse" value="<?=$rosters[0]['nurse_id']??''?>"></div><div class="form-group"><label>Requested shift</label><select name="requested_shift_id"><?php foreach($shifts as $o):?><option value="<?=$o['id']?>"><?=e($o['label'])?></option><?php endforeach;?></select></div><div class="form-group full"><label>Reason</label><textarea name="reason" required></textarea></div><button class="btn">Submit</button></form><script>document.getElementById('roster')?.addEventListener('change',e=>document.getElementById('changeNurse').value=e.target.selectedOptions[0].dataset.nurse)</script><?php endif; ?></div><?php endif;?><div class="card"><h2><?= $nurseScope ? 'My shift-change requests' : 'Requests' ?></h2><div class="table-wrap"><table><tr><th>Nurse</th><th>Date</th><th>Current</th><th>Requested</th><th>Reason</th><th>Status</th><th></th></tr><?php foreach($rows as $r):?><tr><td><?=e($r['full_name'])?></td><td><?=e($r['duty_date'])?></td><td><?=e($r['old_shift'])?></td><td><?=e($r['requested_shift'])?></td><td><?=e($r['reason'])?></td><td><span class="badge <?=e($r['status'])?>"><?=e($r['status'])?></span></td><td><?php if($r['status']==='pending'&&can('shift_change.approve')):?><form method="post" class="actions"><?=csrf_field()?><input type="hidden" name="id" value="<?=$r['id']?>"><button class="btn small" name="action" value="approved">Approve</button><button class="btn danger small" name="action" value="rejected">Reject</button></form><?php endif;?></td></tr><?php endforeach;?><?php if(!$rows):?><tr><td colspan="7" class="muted">No shift-change requests found.</td></tr><?php endif;?></table></div></div><?php require __DIR__.'/includes/footer.php';?>
