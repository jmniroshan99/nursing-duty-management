<?php
require __DIR__ . '/includes/auth.php';

if (!empty($_SESSION['user_id'])) {
    header('Location: ' . BASE_URL . '/dashboard.php');
    exit();
}

$error = '';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {

    verify_csrf();

    $stmt = db()->prepare("
        SELECT u.*, r.name role_name
        FROM users u
        JOIN roles r ON r.id = u.role_id
        WHERE u.username = ?
        AND u.status = 'active'
        LIMIT 1
    ");

    $stmt->execute([post('username')]);

    $user = $stmt->fetch();

    if ($user && password_verify(post('password'), $user['password'])) {

        session_regenerate_id(true);

        $_SESSION['user_id'] = $user['id'];
        $_SESSION['role_id'] = $user['role_id'];
        $_SESSION['last_activity'] = time();

        unset($_SESSION['permissions']);

        db()->prepare("
            UPDATE users
            SET last_login = NOW()
            WHERE id = ?
        ")->execute([$user['id']]);

        audit('login', 'user', (int)$user['id']);

        header('Location: ' . BASE_URL . '/dashboard.php');
        exit();
    }

    $error = 'Invalid username or password.';
    usleep(400000);
}?><!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Login | <?= APP_NAME ?></title><link rel="stylesheet" href="<?= BASE_URL ?>/assets/css/style.css"></head>
<body><div style="min-height:100vh;display:grid;place-items:center;padding:20px;background:radial-gradient(circle at top,#0d9488,#073b4c 45%,#071827)"><div class="card" style="width:min(440px,100%);padding:32px"><img class="login-logo" src="<?= BASE_URL ?>/assets/img/weeraketiya-logo.jfif" alt="Weeraketiya Divisional Hospital logo"><h2 style="text-align:center;margin-bottom:4px">Weeraketiya Divisional Hospital</h2><p class="muted" style="text-align:center">Nursing Duty Management System</p><?php if($error): ?><div class="alert error"><?= e($error) ?></div><?php endif; ?><form method="post" action="<?= BASE_URL ?>/login.php"><?= csrf_field() ?><div class="form-group"><label>Username</label><input name="username" required autofocus autocomplete="username"></div><div class="form-group" style="margin-top:14px"><label>Password</label><input type="password" name="password" required autocomplete="current-password"></div><button class="btn" style="width:100%;margin-top:20px">Secure Login</button></form><p class="muted" style="font-size:12px;text-align:center;margin-top:16px">Demo users: admin, sister, doctor, nurse / Admin@123</p></div></div></body></html>
