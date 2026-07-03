<?php
declare(strict_types=1);

if (session_status() !== PHP_SESSION_ACTIVE) {
    session_set_cookie_params(['httponly'=>true, 'samesite'=>'Lax', 'secure'=>isset($_SERVER['HTTPS'])]);
    session_start();
}
require_once __DIR__ . '/../config/config.php';
require_once __DIR__ . '/functions.php';
require_once __DIR__ . '/csrf.php';

function require_login(): void
{
    if (empty($_SESSION['user_id'])) { flash('error', 'Please sign in to continue.'); redirect('login.php'); }
    if (time() - ($_SESSION['last_activity'] ?? time()) > 3600) { session_unset(); session_destroy(); redirect('login.php?expired=1'); }
    $_SESSION['last_activity'] = time();
}
function current_user(): array
{
    static $user;
    if (!$user && !empty($_SESSION['user_id'])) {
        $stmt = db()->prepare('SELECT u.*, r.name role_name FROM users u JOIN roles r ON r.id=u.role_id WHERE u.id=? AND u.status="active"');
        $stmt->execute([$_SESSION['user_id']]); $user = $stmt->fetch() ?: [];
    }
    return $user ?? [];
}

require_once __DIR__ . '/permissions.php';

