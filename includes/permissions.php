<?php
declare(strict_types=1);

function permissions(): array
{
    if (!isset($_SESSION['permissions'])) {
        $stmt = db()->prepare('SELECT p.code FROM permissions p JOIN role_permissions rp ON rp.permission_id=p.id WHERE rp.role_id=?');
        $stmt->execute([$_SESSION['role_id'] ?? 0]);
        $_SESSION['permissions'] = $stmt->fetchAll(PDO::FETCH_COLUMN);
    }
    return $_SESSION['permissions'];
}

function can(string $permission): bool
{
    return in_array('*', permissions(), true) || in_array($permission, permissions(), true);
}

function role_name(): string
{
    $user = current_user();
    return (string)($user['role_name'] ?? '');
}

function has_role(string|array $roles): bool
{
    $roles = is_array($roles) ? $roles : [$roles];
    return in_array(role_name(), $roles, true);
}

function current_nurse_id(): ?int
{
    static $cached = false;
    static $nurseId = null;

    if ($cached) {
        return $nurseId;
    }

    $cached = true;
    if (empty($_SESSION['user_id'])) {
        return null;
    }

    $stmt = db()->prepare('SELECT id FROM nurses WHERE user_id=? AND status="active" LIMIT 1');
    $stmt->execute([$_SESSION['user_id']]);
    $id = $stmt->fetchColumn();
    $nurseId = $id ? (int)$id : null;
    return $nurseId;
}

function nurse_self_scope(): bool
{
    return has_role('Nurse') && !can('nurses.view') && !can('roster.manage');
}

function require_permission(string $permission): void
{
    if (!can($permission)) {
        http_response_code(403);
        require __DIR__ . '/header.php';
        echo '<div class="card"><h2>Access denied</h2><p>You do not have permission for this action.</p></div>';
        require __DIR__ . '/footer.php';
        exit;
    }
}
