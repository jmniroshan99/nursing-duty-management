<?php
require __DIR__.'/includes/auth.php';
require_login();
require_permission('notifications.view');
$pageTitle='Notifications';
if($_SERVER['REQUEST_METHOD']==='POST'){
    verify_csrf();
    db()->prepare('UPDATE notifications SET is_read=1 WHERE user_id=?')->execute([$_SESSION['user_id']]);
    redirect('notifications.php');
}
$q=db()->prepare('SELECT * FROM notifications WHERE user_id=? ORDER BY created_at DESC');
$q->execute([$_SESSION['user_id']]);
$rows=$q->fetchAll();
require __DIR__.'/includes/header.php';
?><div class="card"><div class="actions"><h2 style="margin-right:auto">Your notifications</h2><form method="post"><?=csrf_field()?><button class="btn secondary">Mark all read</button></form></div><?php foreach($rows as $r):?><div style="padding:14px;border-bottom:1px solid var(--border);opacity:<?=$r['is_read']?'.65':'1'?>"><b><?=e($r['title'])?></b><p><?=e($r['message'])?></p><small class="muted"><?=e($r['created_at'])?></small></div><?php endforeach;?><?php if(!$rows):?><p class="muted">No notifications.</p><?php endif;?></div><?php require __DIR__.'/includes/footer.php';?>
