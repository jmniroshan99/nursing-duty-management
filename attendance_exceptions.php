<?php
require __DIR__ . '/includes/auth.php';
require_login();
require_permission('attendance.manage');
$pageTitle='Attendance Exceptions';
if ($_SERVER['REQUEST_METHOD']==='POST') {
    verify_csrf();
    if (table_exists('attendance_exceptions')) {
        $stmt=db()->prepare('INSERT INTO attendance_exceptions (nurse_id,exception_date,mismatch_type,requested_fix,reason,status,requested_by) VALUES (?,?,?,?,?,?,?)');
        $stmt->execute([(int)post('nurse_id'),post('exception_date'),post('mismatch_type'),post('requested_fix'),post('reason'),'pending',$_SESSION['user_id']]);
        audit('create','attendance_exception',null,'New attendance exception requested');
        flash('success','Exception request saved.'); redirect('attendance_exceptions.php');
    }
}
$nurses = db()->query('SELECT id,employee_no,full_name FROM nurses WHERE status="active" ORDER BY full_name')->fetchAll();
$exceptions = table_exists('attendance_exceptions') ? db()->query('SELECT ae.*, n.full_name FROM attendance_exceptions ae JOIN nurses n ON n.id=ae.nurse_id ORDER BY ae.created_at DESC LIMIT 40')->fetchAll() : [];
require __DIR__.'/includes/header.php'; ?>
<div class="grid two-col">
 <div class="card"><h2>Supervisor-certified exception</h2><p class="muted">Use when QR/biometric/mobile punch is missing due to outage, emergency redeployment, or approved manual correction.</p>
 <form method="post"><?= csrf_field() ?><div class="form-group"><label>Nurse</label><select name="nurse_id" required><?php foreach($nurses as $n): ?><option value="<?= (int)$n['id'] ?>"><?= e($n['employee_no'].' - '.$n['full_name']) ?></option><?php endforeach; ?></select></div><div class="form-group"><label>Date</label><input type="date" name="exception_date" value="<?= date('Y-m-d') ?>" required></div><div class="form-group"><label>Mismatch Type</label><select name="mismatch_type"><option>missing_check_in</option><option>missing_check_out</option><option>wrong_unit</option><option>emergency_redeploy</option><option>offline_sync</option></select></div><div class="form-group"><label>Requested Fix</label><input name="requested_fix" placeholder="Example: check in 07:05 at Emergency Ward"></div><div class="form-group"><label>Reason</label><textarea name="reason" rows="4"></textarea></div><button class="btn">Save Exception</button></form></div>
 <div class="card"><h2>Recent exceptions</h2><div class="table-wrap"><table><tr><th>Nurse</th><th>Date</th><th>Type</th><th>Status</th></tr><?php foreach($exceptions as $e): ?><tr><td><?= e($e['full_name']) ?></td><td><?= e($e['exception_date']) ?></td><td><?= e($e['mismatch_type']) ?></td><td><span class="badge"><?= e($e['status']) ?></span></td></tr><?php endforeach; ?><?php if(!$exceptions): ?><tr><td colspan="4" class="muted">No exception records yet. Import research_integration.sql first.</td></tr><?php endif; ?></table></div></div>
</div>
<?php require __DIR__.'/includes/footer.php'; ?>
