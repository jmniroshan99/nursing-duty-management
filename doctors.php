<?php
require __DIR__.'/includes/auth.php'; require_login(); require_permission('doctors.view'); $pageTitle='Doctors';
$rows=db()->query("SELECT d.*, h.name hospital FROM doctors d JOIN hospitals h ON h.id=d.hospital_id ORDER BY d.full_name")->fetchAll();
require __DIR__.'/includes/header.php'; ?>
<div class="card"><h2>Doctors directory</h2><p class="muted">Clinical staff connected to Weeraketiya Divisional Hospital.</p><div class="table-wrap"><table><tr><th>No</th><th>Name</th><th>Specialization</th><th>Hospital</th><th>Phone</th><th>Email</th><th>Status</th></tr><?php foreach($rows as $r): ?><tr><td><?= e($r['doctor_no']) ?></td><td><?= e($r['full_name']) ?></td><td><?= e($r['specialization']) ?></td><td><?= e($r['hospital']) ?></td><td><?= e($r['phone']) ?></td><td><?= e($r['email']) ?></td><td><span class="badge"><?= e($r['status']) ?></span></td></tr><?php endforeach; ?><?php if(!$rows): ?><tr><td colspan="7" class="muted">No doctors found. Import database/schema.sql again.</td></tr><?php endif; ?></table></div></div>
<?php require __DIR__.'/includes/footer.php'; ?>
