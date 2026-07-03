<?php
require __DIR__ . '/includes/auth.php';
require_login();
require_permission('backup.manage');

$pageTitle = 'Backup Plan';

function backup_dir(): string
{
    return __DIR__ . '/storage/backups';
}

function backup_public_name(string $filename): bool
{
    return (bool)preg_match('/^nursing-duty-backup-\d{8}-\d{6}\.sql$/', $filename);
}

function sql_ident(string $name): string
{
    return '`' . str_replace('`', '``', $name) . '`';
}

function backup_setting(string $key, string $fallback): string
{
    try {
        $stmt = db()->prepare('SELECT setting_value FROM settings WHERE setting_key=? LIMIT 1');
        $stmt->execute([$key]);
        $value = $stmt->fetchColumn();
        return $value !== false && $value !== null && $value !== '' ? (string)$value : $fallback;
    } catch (Throwable $e) {
        return $fallback;
    }
}

function ensure_backup_dir(): void
{
    $dir = backup_dir();
    if (!is_dir($dir)) {
        mkdir($dir, 0750, true);
    }
    $htaccess = $dir . '/.htaccess';
    if (!is_file($htaccess)) {
        file_put_contents($htaccess, "Options -Indexes\nRequire all denied\n");
    }
}

function list_backups(): array
{
    ensure_backup_dir();
    $files = glob(backup_dir() . '/nursing-duty-backup-*.sql') ?: [];
    usort($files, static fn($a, $b) => filemtime($b) <=> filemtime($a));

    return array_map(static function (string $path): array {
        return [
            'name' => basename($path),
            'size' => filesize($path) ?: 0,
            'created' => filemtime($path) ?: time(),
        ];
    }, $files);
}

function delete_old_backups(int $retentionDays): int
{
    if ($retentionDays < 1) {
        return 0;
    }
    $deleted = 0;
    $cutoff = time() - ($retentionDays * 86400);
    foreach (glob(backup_dir() . '/nursing-duty-backup-*.sql') ?: [] as $path) {
        if (is_file($path) && filemtime($path) < $cutoff) {
            if (@unlink($path)) {
                $deleted++;
            }
        }
    }
    return $deleted;
}

function create_database_backup(string $targetFile): array
{
    @set_time_limit(0);
    $pdo = db();
    $tables = $pdo->query('SHOW FULL TABLES')->fetchAll(PDO::FETCH_NUM);
    $fh = fopen($targetFile, 'wb');
    if (!$fh) {
        throw new RuntimeException('Unable to create the backup file. Check storage/backups folder permissions.');
    }

    $totalRows = 0;
    $tableCount = 0;
    fwrite($fh, "-- Nursing Duty Management System backup\n");
    fwrite($fh, '-- Created: ' . date('Y-m-d H:i:s') . " Asia/Colombo\n");
    fwrite($fh, '-- Database: ' . DB_NAME . "\n\n");
    fwrite($fh, "SET SQL_MODE = 'NO_AUTO_VALUE_ON_ZERO';\nSET FOREIGN_KEY_CHECKS = 0;\nSTART TRANSACTION;\n\n");

    foreach ($tables as $tableRow) {
        $table = (string)$tableRow[0];
        $type = strtoupper((string)($tableRow[1] ?? 'BASE TABLE'));
        if ($type !== 'BASE TABLE') {
            continue;
        }

        $tableCount++;
        fwrite($fh, "-- --------------------------------------------------------\n");
        fwrite($fh, "-- Table structure for {$table}\n");
        fwrite($fh, 'DROP TABLE IF EXISTS ' . sql_ident($table) . ";\n");
        $createStmt = $pdo->query('SHOW CREATE TABLE ' . sql_ident($table))->fetch(PDO::FETCH_NUM);
        fwrite($fh, (string)$createStmt[1] . ";\n\n");

        $stmt = $pdo->query('SELECT * FROM ' . sql_ident($table));
        $columns = [];
        $columnList = '';
        $rowCount = 0;
        while ($row = $stmt->fetch(PDO::FETCH_ASSOC)) {
            if (!$columns) {
                $columns = array_keys($row);
                $columnList = implode(',', array_map('sql_ident', $columns));
                fwrite($fh, "-- Data for {$table}\n");
            }
            $values = [];
            foreach ($columns as $column) {
                $value = $row[$column];
                $values[] = $value === null ? 'NULL' : $pdo->quote((string)$value);
            }
            fwrite($fh, 'INSERT INTO ' . sql_ident($table) . " ({$columnList}) VALUES (" . implode(',', $values) . ");\n");
            $rowCount++;
            $totalRows++;
        }
        fwrite($fh, "\n");
    }

    fwrite($fh, "COMMIT;\nSET FOREIGN_KEY_CHECKS = 1;\n");
    fclose($fh);

    return [
        'tables' => $tableCount,
        'rows' => $totalRows,
        'size' => filesize($targetFile) ?: 0,
    ];
}

function size_label(int $bytes): string
{
    if ($bytes >= 1048576) {
        return number_format($bytes / 1048576, 2) . ' MB';
    }
    if ($bytes >= 1024) {
        return number_format($bytes / 1024, 2) . ' KB';
    }
    return $bytes . ' B';
}

ensure_backup_dir();

if (isset($_GET['download'])) {
    $filename = basename((string)$_GET['download']);
    if (!backup_public_name($filename)) {
        http_response_code(400);
        exit('Invalid backup file.');
    }
    $path = backup_dir() . '/' . $filename;
    if (!is_file($path)) {
        http_response_code(404);
        exit('Backup file not found.');
    }
    audit('download backup', 'backup', null, $filename);
    header('Content-Type: application/sql');
    header('Content-Disposition: attachment; filename="' . $filename . '"');
    header('Content-Length: ' . filesize($path));
    header('Cache-Control: no-store, no-cache, must-revalidate');
    readfile($path);
    exit;
}

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    verify_csrf();
    $action = post('action');

    if ($action === 'create') {
        try {
            $filename = 'nursing-duty-backup-' . date('Ymd-His') . '.sql';
            $path = backup_dir() . '/' . $filename;
            $result = create_database_backup($path);
            $deleted = delete_old_backups((int)backup_setting('backup_retention_days', '14'));
            audit('create backup', 'backup', null, $filename . ' | tables=' . $result['tables'] . ' rows=' . $result['rows']);
            flash('success', 'Backup created: ' . $filename . ' (' . size_label((int)$result['size']) . '). Old backups removed: ' . $deleted . '.');
        } catch (Throwable $e) {
            audit('backup failed', 'backup', null, $e->getMessage());
            flash('error', 'Backup failed: ' . $e->getMessage());
        }
        redirect('backup.php');
    }

    if ($action === 'delete') {
        $filename = basename(post('filename'));
        if (backup_public_name($filename)) {
            $path = backup_dir() . '/' . $filename;
            if (is_file($path) && @unlink($path)) {
                audit('delete backup', 'backup', null, $filename);
                flash('success', 'Backup deleted: ' . $filename);
            } else {
                flash('error', 'Backup file could not be deleted.');
            }
        } else {
            flash('error', 'Invalid backup filename.');
        }
        redirect('backup.php');
    }
}

$backups = list_backups();
$latest = $backups[0] ?? null;
$frequency = backup_setting('backup_frequency', 'Daily 11:00 PM + before every deployment');
$retention = backup_setting('backup_retention_days', '14');
$rpo = backup_setting('backup_rpo', '24 hours');
$rto = backup_setting('backup_rto', '2 hours');
$offsite = backup_setting('backup_offsite_location', 'External drive / secure cloud storage');
require __DIR__ . '/includes/header.php';
?>
<div class="backup-hero card">
  <div>
    <h2>System backup and recovery plan</h2>
    <p class="muted">Protect database records, duty rosters, attendance, leave requests, users, audit logs, settings, and uploaded documents.</p>
  </div>
  <form method="post">
    <?= csrf_field() ?>
    <input type="hidden" name="action" value="create">
    <button class="btn" type="submit"><?= ui_icon('backup') ?> Create manual backup</button>
  </form>
</div>

<div class="stats-grid backup-grid">
  <div class="stat"><span>Latest backup</span><b><?= $latest ? e(date('Y-m-d H:i', $latest['created'])) : 'Not created yet' ?></b><small><?= $latest ? e(size_label((int)$latest['size'])) : 'Create the first backup now' ?></small></div>
  <div class="stat"><span>Backup frequency</span><b><?= e($frequency) ?></b><small>Manual button available for emergency backup</small></div>
  <div class="stat"><span>Retention</span><b><?= e($retention) ?> days</b><small>Older local backup files are auto-cleaned</small></div>
  <div class="stat"><span>Recovery target</span><b>RPO <?= e($rpo) ?></b><small>RTO <?= e($rto) ?></small></div>
</div>

<div class="card">
  <h2>Backup files</h2>
  <p class="muted">Backup files are stored in <code>storage/backups</code>. Copy important backups to: <b><?= e($offsite) ?></b>.</p>
  <div class="table-wrap">
    <table>
      <tr><th>File</th><th>Created</th><th>Size</th><th>Actions</th></tr>
      <?php if (!$backups): ?>
        <tr><td colspan="4" class="muted">No backup files available yet.</td></tr>
      <?php endif; ?>
      <?php foreach ($backups as $file): ?>
        <tr>
          <td><?= e($file['name']) ?></td>
          <td><?= e(date('Y-m-d H:i:s', $file['created'])) ?></td>
          <td><?= e(size_label((int)$file['size'])) ?></td>
          <td class="actions inline-actions">
            <a class="btn small secondary" href="?download=<?= urlencode($file['name']) ?>">Download</a>
            <form method="post" style="display:inline" data-confirm="Delete this backup file?">
              <?= csrf_field() ?>
              <input type="hidden" name="action" value="delete">
              <input type="hidden" name="filename" value="<?= e($file['name']) ?>">
              <button class="btn small danger" type="submit">Delete</button>
            </form>
          </td>
        </tr>
      <?php endforeach; ?>
    </table>
  </div>
</div>

<div class="card">
  <h2>Backup policy</h2>
  <div class="policy-grid">
    <div class="policy-card"><b>1. Daily database backup</b><p>Run a full MySQL backup every night after duty updates are finished.</p></div>
    <div class="policy-card"><b>2. Pre-change backup</b><p>Create a manual backup before importing SQL, changing access roles, or updating files.</p></div>
    <div class="policy-card"><b>3. Off-site copy</b><p>Copy the latest backup and uploaded files to a secure external drive or cloud account.</p></div>
    <div class="policy-card"><b>4. Restore test</b><p>Test restoration monthly on a separate local database before depending on a backup.</p></div>
  </div>
</div>

<div class="card">
  <h2>Recovery steps</h2>
  <ol class="plan-list">
    <li>Put the system into maintenance mode and stop new roster/attendance entries.</li>
    <li>Open phpMyAdmin or MySQL command line and create a temporary database first.</li>
    <li>Import the selected <code>.sql</code> backup and check users, nurses, duty rosters, attendance, leave, and reports.</li>
    <li>When verified, replace the damaged database or update <code>config/config.php</code> to point to the restored database.</li>
    <li>Check login, role permissions, reports, and audit logs before allowing users back into the system.</li>
  </ol>
</div>

<div class="card warning-card">
  <h2>Important security notes</h2>
  <p>Do not keep the only backup inside the web server. A server failure can remove both the system and backup. Download and store encrypted copies outside the computer.</p>
  <p>Only Admin users should access this page. Every create, download, and delete action is recorded in Audit Logs.</p>
</div>
<?php require __DIR__ . '/includes/footer.php'; ?>
