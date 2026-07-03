<?php
require __DIR__ . '/includes/auth.php';
require_login();
require_permission('dashboard.view');
$pageTitle='Dashboard';

$nurseScope = nurse_self_scope();
$ownNurseId = current_nurse_id();

if($nurseScope){
    $dutyStmt=db()->prepare("SELECT COUNT(*) FROM duty_sessions WHERE nurse_id=? AND session_date=CURDATE() AND status IN ('assigned','in_progress')");
    $dutyStmt->execute([$ownNurseId ?? 0]);
    $leaveStmt=db()->prepare("SELECT COUNT(*) FROM leave_requests WHERE nurse_id=? AND status='pending'");
    $leaveStmt->execute([$ownNurseId ?? 0]);
    $changeStmt=db()->prepare("SELECT COUNT(*) FROM shift_change_requests WHERE nurse_id=? AND status='pending'");
    $changeStmt->execute([$ownNurseId ?? 0]);
    $stats=[
        'active_nurses'=>$ownNurseId ? 1 : 0,
        'today_duties'=>(int)$dutyStmt->fetchColumn(),
        'active_doctors'=>(int)db()->query("SELECT COUNT(*) FROM doctors WHERE status='active'")->fetchColumn(),
        'pending_leave'=>(int)$leaveStmt->fetchColumn(),
        'pending_changes'=>(int)$changeStmt->fetchColumn()
    ];
    $q=db()->prepare("SELECT n.full_name,w.name ward,d.session_name shift,d.start_time,d.end_time,d.duty_type FROM duty_sessions d JOIN nurses n ON n.id=d.nurse_id JOIN wards w ON w.id=d.ward_id WHERE d.nurse_id=? AND d.session_date=CURDATE() AND d.status IN ('assigned','in_progress') ORDER BY d.start_time,w.name LIMIT 25");
    $q->execute([$ownNurseId ?? 0]);
    $todayDuties=$q->fetchAll();
    $shortages=[];
}else{
    $stats=['active_nurses'=>(int)db()->query("SELECT COUNT(*) FROM nurses WHERE status='active'")->fetchColumn(),'today_duties'=>(int)db()->query("SELECT COUNT(*) FROM duty_sessions WHERE session_date=CURDATE() AND status IN ('assigned','in_progress')")->fetchColumn(),'active_doctors'=>(int)db()->query("SELECT COUNT(*) FROM doctors WHERE status='active'")->fetchColumn(),'pending_leave'=>(int)db()->query("SELECT COUNT(*) FROM leave_requests WHERE status='pending'")->fetchColumn(),'pending_changes'=>(int)db()->query("SELECT COUNT(*) FROM shift_change_requests WHERE status='pending'")->fetchColumn()];
    $todayDuties=db()->query("SELECT n.full_name,w.name ward,d.session_name shift,d.start_time,d.end_time,d.duty_type FROM duty_sessions d JOIN nurses n ON n.id=d.nurse_id JOIN wards w ON w.id=d.ward_id WHERE d.session_date=CURDATE() AND d.status IN ('assigned','in_progress') ORDER BY d.start_time,w.name LIMIT 25")->fetchAll();
    $shortages=db()->query("SELECT w.name, w.required_morning+w.required_evening+w.required_night required_count, COUNT(d.id) assigned FROM wards w LEFT JOIN duty_sessions d ON d.ward_id=w.id AND d.session_date=CURDATE() AND d.status IN ('assigned','in_progress') WHERE w.status='active' GROUP BY w.id HAVING assigned < required_count")->fetchAll();
}
$logs=can('audit.view') ? db()->query("SELECT a.action,a.entity_type,a.created_at,u.full_name FROM audit_logs a LEFT JOIN users u ON u.id=a.user_id ORDER BY a.created_at DESC LIMIT 8")->fetchAll() : [];
require __DIR__.'/includes/header.php'; ?>
<div class="grid stats">
 <div class="card stat"><strong data-stat="active_nurses"><?= $stats['active_nurses'] ?></strong><span><?= $nurseScope ? 'My Profile' : 'Active Nurses' ?></span><small class="muted" data-updated>Live dashboard</small></div>
 <div class="card stat"><strong data-stat="today_duties"><?= $stats['today_duties'] ?></strong><span><?= $nurseScope ? 'My Today Sessions' : 'Today Sessions' ?></span><small class="muted">Auto refresh every 30s</small></div>
 <div class="card stat"><strong data-stat="active_doctors"><?= $stats['active_doctors'] ?></strong><span>Active Doctors</span><small class="muted">Clinical support</small></div>
 <div class="card stat"><strong data-stat="pending_leave"><?= $stats['pending_leave'] ?></strong><span><?= $nurseScope ? 'My Pending Leave' : 'Pending Leave' ?></span><small class="muted">Approval queue</small></div>
 <div class="card stat"><strong data-stat="pending_changes"><?= $stats['pending_changes'] ?></strong><span><?= $nurseScope ? 'My Pending Changes' : 'Pending Shift Changes' ?></span><small class="muted">Swap requests</small></div>
</div>
<div class="grid two-col" data-widgets>
 <div class="card" data-widget="duties"><span class="widget-tools">Drag to rearrange</span><h2><?= $nurseScope ? "My today's duty sessions" : "Today's duty sessions" ?></h2><div class="table-wrap"><table><tr><th>Nurse</th><th>Ward</th><th>Session</th><th>Time</th><th>Type</th></tr><?php foreach($todayDuties as $d): ?><tr><td><?= e($d['full_name']) ?></td><td><?= e($d['ward']) ?></td><td><span class="badge"><?= e($d['shift']) ?></span></td><td><?= e(substr($d['start_time'],0,5)) ?>-<?= e(substr($d['end_time'],0,5)) ?></td><td><?= e($d['duty_type']) ?></td></tr><?php endforeach; ?><?php if(!$todayDuties): ?><tr><td colspan="5" class="muted">No duties assigned today.</td></tr><?php endif; ?></table></div></div>
 <?php if(!$nurseScope): ?><div class="card" data-widget="shortages"><span class="widget-tools">Drag to rearrange</span><h2>Ward shortage alerts</h2><?php foreach($shortages as $s): ?><p>⚠ <b><?= e($s['name']) ?></b> — <?= (int)$s['assigned'] ?>/<?= (int)$s['required_count'] ?> assigned</p><?php endforeach; ?><?php if(!$shortages): ?><p class="muted">All ward requirements are covered.</p><?php endif; ?><h3>Quick actions</h3><div class="actions"><?php if(can('roster.manage')): ?><a class="btn" href="roster.php">Assign duty</a><?php endif; ?><?php if(can('attendance.manage')): ?><a class="btn secondary" href="attendance.php">Mark attendance</a><?php endif; ?><?php if(can('reports.view')): ?><a class="btn secondary" href="reports.php">Generate reports</a><?php endif; ?></div></div><?php endif; ?>
 <?php if(can('audit.view')): ?><div class="card" data-widget="activity"><span class="widget-tools">Drag to rearrange</span><h2>Activity timeline</h2><div class="timeline"><?php foreach($logs as $l): ?><div class="timeline-item"><b><?= e($l['action']) ?></b> <span class="muted"><?= e($l['entity_type'] ?? '') ?></span><br><small><?= e($l['full_name'] ?? 'System') ?> · <?= e($l['created_at']) ?></small></div><?php endforeach; ?><?php if(!$logs): ?><p class="muted">No activity yet.</p><?php endif; ?></div></div><?php endif; ?>
 <div class="card" data-widget="exports"><span class="widget-tools">Drag to rearrange</span><h2>Power tools</h2><p class="muted">Use global search, keyboard shortcuts, quick actions, and report exports.</p><div class="actions"><?php if(can('reports.view')): ?><a class="btn" href="reports.php">Open Reports</a><?php endif; ?><?php if(can('settings.manage')): ?><a class="btn secondary" href="settings.php">Theme Settings</a><?php endif; ?></div><p><b>Shortcuts:</b> Alt+D Dashboard · Alt+R Reports · Alt+S Search</p></div>
</div>
<?php require __DIR__.'/includes/footer.php'; ?>
