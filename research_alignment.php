<?php
require __DIR__ . '/includes/auth.php';
require_login();
require_permission('reports.view');
$pageTitle='Research Compliance Integration';
$kpis = [
 'active_nurses'=>safe_count("SELECT COUNT(*) FROM nurses WHERE status='active'"),
 'today_sessions'=>safe_count("SELECT COUNT(*) FROM duty_sessions WHERE session_date=CURDATE()"),
 'qr_events'=>table_exists('attendance_events')?safe_count("SELECT COUNT(*) FROM attendance_events WHERE source_mode='qr' AND DATE(event_time)=CURDATE()"):0,
 'exceptions'=>table_exists('attendance_exceptions')?safe_count("SELECT COUNT(*) FROM attendance_exceptions WHERE status='pending'"):0,
 'extra_duty'=>table_exists('extra_duty_claims')?safe_count("SELECT COUNT(*) FROM extra_duty_claims WHERE approval_status='pending'"):0,
];
require __DIR__.'/includes/header.php'; ?>
<div class="grid stats">
 <div class="card stat"><strong><?= $kpis['active_nurses'] ?></strong><span>Active Nurses</span><small class="muted">Employee registry</small></div>
 <div class="card stat"><strong><?= $kpis['today_sessions'] ?></strong><span>Today Duty Sessions</span><small class="muted">Ward-level roster</small></div>
 <div class="card stat"><strong><?= $kpis['qr_events'] ?></strong><span>QR Events Today</span><small class="muted">Secondary attendance mode</small></div>
 <div class="card stat"><strong><?= $kpis['exceptions'] ?></strong><span>Pending Exceptions</span><small class="muted">Supervisor review</small></div>
 <div class="card stat"><strong><?= $kpis['extra_duty'] ?></strong><span>Extra Duty Claims</span><small class="muted">36-hour rule workflow</small></div>
</div>
<div class="grid two-col">
 <div class="card"><h2>Research-based workflow now mapped</h2><ol><li>Ward/unit demand input</li><li>Draft roster by Ward Sister / In-charge Nursing Officer</li><li>Review by Matron / Nursing Superintendent</li><li>Operational approval by MOIC / Hospital Admin</li><li>Publish roster to nurse app, kiosk, and ward board</li><li>Live attendance by biometric/QR/mobile/manual exception</li><li>Extra duty, overtime, leave and payroll evidence export</li></ol></div>
 <div class="card"><h2>Compliance controls</h2><p>Attendance register, extra-duty register, leave register, immutable audit logs, source-mode tracking, QR fallback, supervisor-certified exceptions, rate table versioning, and no-delete correction workflow.</p><div class="actions"><a class="btn" href="qr_attendance.php">Open QR Scanner</a><a class="btn secondary" href="attendance_exceptions.php">Review Exceptions</a></div></div>
 <div class="card"><h2>Attendance mode hierarchy</h2><table><tr><th>Mode</th><th>Use</th></tr><tr><td>Biometric / Fingerprint</td><td>Primary where approved</td></tr><tr><td>QR Scanner</td><td>Secondary supervised kiosk mode</td></tr><tr><td>Mobile / Offline</td><td>Field or outage workflow</td></tr><tr><td>Manual Exception</td><td>Supervisor-certified correction</td></tr></table></div>
 <div class="card"><h2>KPI pack</h2><p>Staffing coverage, attendance integrity, exception management, workload fairness, financial control, leave pressure, operations continuity, and system health.</p></div>
</div>
<?php require __DIR__.'/includes/footer.php'; ?>
