<?php
declare(strict_types=1);

function e(?string $value): string { return htmlspecialchars($value ?? '', ENT_QUOTES, 'UTF-8'); }
function redirect(string $path): never
{
    $base = rtrim(BASE_URL, '/');
    $target = $base . '/' . ltrim($path, '/');
    header('Location: ' . $target);
    exit;
}
function flash(string $type, string $message): void { $_SESSION['flash'] = compact('type', 'message'); }
function old(string $key, string $default = ''): string { return e((string)($_POST[$key] ?? $default)); }
function post(string $key, string $default = ''): string { return trim((string)($_POST[$key] ?? $default)); }
function valid_date(string $date): bool { $d = DateTime::createFromFormat('Y-m-d', $date); return $d && $d->format('Y-m-d') === $date; }

function audit(string $action, string $entity = '', ?int $entityId = null, string $details = ''): void
{
    try {
        $stmt = db()->prepare('INSERT INTO audit_logs (user_id, action, entity_type, entity_id, details, ip_address) VALUES (?, ?, ?, ?, ?, ?)');
        $stmt->execute([$_SESSION['user_id'] ?? null, $action, $entity, $entityId, $details, $_SERVER['REMOTE_ADDR'] ?? '']);
    } catch (Throwable $e) { /* Auditing must not break the requested action. */ }
}

function notify(int $userId, string $title, string $message): void
{
    $stmt = db()->prepare('INSERT INTO notifications (user_id, title, message) VALUES (?, ?, ?)');
    $stmt->execute([$userId, $title, $message]);
}

function options(string $table, string $label = 'name', ?int $hospitalId = null): array
{
    $allowed = ['hospitals', 'wards', 'nurses', 'roles', 'shifts'];
    if (!in_array($table, $allowed, true)) return [];
    $sql = "SELECT id, {$label} AS label FROM {$table}";
    $params = [];
    if ($hospitalId && in_array($table, ['wards', 'nurses'], true)) { $sql .= ' WHERE hospital_id = ?'; $params[] = $hospitalId; }
    $sql .= ' ORDER BY label';
    $stmt = db()->prepare($sql); $stmt->execute($params); return $stmt->fetchAll();
}


function table_exists(string $table): bool
{
    try {
        $stmt = db()->prepare('SHOW TABLES LIKE ?');
        $stmt->execute([$table]);
        return (bool)$stmt->fetchColumn();
    } catch (Throwable $e) { return false; }
}

function safe_count(string $sql): int
{
    try { return (int)db()->query($sql)->fetchColumn(); }
    catch (Throwable $e) { return 0; }
}
