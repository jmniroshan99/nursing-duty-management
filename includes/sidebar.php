<?php
require_once __DIR__ . '/ui_icons.php';
$nav = [
 ['dashboard.php','dashboard','Dashboard','dashboard.view'],
 ['users.php','users','Users','users.view'],
 ['hospitals.php','hospital','Hospitals','hospitals.view'],
 ['wards.php','wards','Wards','wards.view'],
 ['nurses.php','nurse','Nurses','nurses.view'],
 ['doctors.php','doctor','Doctors','doctors.view'],
 ['roster.php','roster','Duty Roster','roster.view'],
 ['attendance.php','attendance','Attendance','attendance.view'],
 ['qr_attendance.php','qr','QR Scanner','attendance.manage'],
 ['attendance_exceptions.php','flag','Exceptions','attendance.manage'],
 ['leave.php','leave','Leave','leave.view'],
 ['shift_change.php','shift','Shift Changes','shift_change.view'],
 ['emergency.php','emergency','Emergency Duty','emergency.view'],
 ['reports.php','reports','Reports','reports.view'],
 ['backup.php','backup','Backup Plan','backup.manage'],
 ['notifications.php','notifications','Notifications','notifications.view'],
 ['audit_logs.php','audit','Audit Logs','audit.view'],
 ['research_alignment.php','compliance','Research Compliance','reports.view'],
 ['settings.php','settings','Settings','settings.manage']
];
?>
<nav class="sidebar-nav" aria-label="Application sections">
<?php foreach ($nav as [$file,$icon,$label,$permission]): if (!can($permission)) continue; ?>
<a class="nav-link <?= basename($_SERVER['PHP_SELF'])===$file?'active':'' ?>" href="<?= BASE_URL ?>/<?= $file ?>"><span class="nav-icon"><?= ui_icon($icon) ?></span><span class="nav-label"><?= e($label) ?></span></a>
<?php endforeach; ?>
<a class="nav-link nav-logout" href="<?= BASE_URL ?>/logout.php" data-confirm="Are you sure you want to logout?"><span class="nav-icon"><?= ui_icon('logout') ?></span><span class="nav-label">Logout</span></a>
</nav>
