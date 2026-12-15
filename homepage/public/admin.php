<?php
declare(strict_types=1);
require __DIR__ . '/../app/bootstrap.php';
require __DIR__ . '/../app/layout.php';

$admin = require_admin();
$tab = ($_GET['tab'] ?? 'anfragen') === 'feedback' ? 'feedback' : 'anfragen';
$filter = (string)($_GET['status'] ?? 'offen');
$search = trim((string)($_GET['suche'] ?? ''));

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    require_post_csrf();
    $action = (string)($_POST['action'] ?? '');
    $back = '/admin.php?' . http_build_query(['tab' => $tab, 'status' => $filter, 'suche' => $search]);

    if ($action === 'user_status') {
        $ids = array_map('intval', (array)($_POST['ids'] ?? []));
        if (isset($_POST['id'])) {
            $ids[] = (int)$_POST['id'];
        }
        $new = (string)($_POST['new_status'] ?? '');
        if ($ids && isset(ALPHA_STATUS[$new])) {
            $note = trim((string)($_POST['note'] ?? ''));
            foreach (array_unique($ids) as $id) {
                if (isset($_POST['note'])) {
                    q("UPDATE users SET alpha_status = ?, decided_at = ?, admin_note = ? WHERE id = ? AND role <> 'admin'", [$new, now_utc(), mb_substr($note, 0, 255), $id]);
                } else {
                    q("UPDATE users SET alpha_status = ?, decided_at = ? WHERE id = ? AND role <> 'admin'", [$new, now_utc(), $id]);
                }
            }
            flash('ok', count(array_unique($ids)) . ' Anfrage(n) auf „' . ALPHA_STATUS[$new][0] . '“ gesetzt.');
        }
        redirect($back);
    }

    if ($action === 'reset_pw') {
        $id = (int)($_POST['id'] ?? 0);
        $temp = substr(strtr(base64_encode(random_bytes(12)), '+/=', 'xyz'), 0, 14);
        q("UPDATE users SET password_hash = ? WHERE id = ? AND role <> 'admin'", [password_hash($temp, PASSWORD_DEFAULT), $id]);
        $name = q('SELECT username FROM users WHERE id = ?', [$id])->fetchColumn();
        flash('ok', "Neues Passwort für {$name}: {$temp}  (nur jetzt sichtbar, bitte dem Nutzer schicken; er kann es im Konto ändern)");
        redirect($back);
    }

    if ($action === 'feedback') {
        $id = (int)($_POST['id'] ?? 0);
        $new = (string)($_POST['new_status'] ?? '');
        if (isset(FEEDBACK_STATUS[$new])) {
            $reward = mb_substr(trim((string)($_POST['reward'] ?? '')), 0, 120);
            $reply = mb_substr(trim((string)($_POST['reply'] ?? '')), 0, 500);
            if ($new === 'belohnt' && $reward === '') {
                $reward = 'Belohnung im Spiel';
            }
            q('UPDATE feedback SET status = ?, reward = ?, admin_reply = ?, decided_at = ? WHERE id = ?', [$new, $new === 'belohnt' ? $reward : '', $reply, now_utc(), $id]);
            flash('ok', 'Feedback #' . $id . ': ' . FEEDBACK_STATUS[$new][0] . '.');
        }
        redirect($back);
    }
}

// Liste der bestätigten Tester als CSV (z. B. um Belohnungen im Spiel einzutragen).
if (($_GET['export'] ?? '') === 'csv') {
    header('Content-Type: text/csv; charset=utf-8');
    header('Content-Disposition: attachment; filename="kurvenfieber_tester.csv"');
    $out = fopen('php://output', 'w');
    fwrite($out, "\xEF\xBB\xBF");
    fputcsv($out, ['Fahrername', 'E-Mail', 'Status', 'Controller', 'Discord', 'Registriert', 'Downloads', 'Belohnungen'], ';');
    $rows = q("SELECT u.*, (SELECT COUNT(*) FROM feedback f WHERE f.user_id = u.id AND f.status = 'belohnt') AS rewards FROM users u WHERE role <> 'admin' ORDER BY created_at")->fetchAll();
    foreach ($rows as $r) {
        fputcsv($out, [$r['username'], $r['email'], ALPHA_STATUS[$r['alpha_status']][0] ?? '', CONTROLLER[$r['controller']] ?? '', $r['discord'], de_time($r['created_at']), $r['downloads'], $r['rewards']], ';');
    }
    exit;
}

$stats = [];
foreach (q("SELECT alpha_status, COUNT(*) AS n FROM users WHERE role <> 'admin' GROUP BY alpha_status")->fetchAll() as $r) {
    $stats[$r['alpha_status']] = (int)$r['n'];
}
$fbStats = [];
foreach (q('SELECT status, COUNT(*) AS n FROM feedback GROUP BY status')->fetchAll() as $r) {
    $fbStats[$r['status']] = (int)$r['n'];
}
$downloads = (int)q('SELECT COALESCE(SUM(downloads), 0) FROM users')->fetchColumn();

$where = [];
$params = [];
if ($tab === 'anfragen') {
    $where[] = "role <> 'admin'";
    if (isset(ALPHA_STATUS[$filter])) {
        $where[] = 'alpha_status = ?';
        $params[] = $filter;
    }
    if ($search !== '') {
        $where[] = '(username LIKE ? OR email LIKE ? OR discord LIKE ?)';
        array_push($params, "%$search%", "%$search%", "%$search%");
    }
    $rows = q('SELECT * FROM users WHERE ' . implode(' AND ', $where) . ' ORDER BY created_at ASC LIMIT 500', $params)->fetchAll();
} else {
    if (isset(FEEDBACK_STATUS[$filter])) {
        $where[] = 'f.status = ?';
        $params[] = $filter;
    }
    if ($search !== '') {
        $where[] = '(f.title LIKE ? OR f.body LIKE ? OR u.username LIKE ?)';
        array_push($params, "%$search%", "%$search%", "%$search%");
    }
    $sql = 'SELECT f.*, u.username FROM feedback f JOIN users u ON u.id = f.user_id' . ($where ? ' WHERE ' . implode(' AND ', $where) : '') . ' ORDER BY f.created_at ASC LIMIT 500';
    $rows = q($sql, $params)->fetchAll();
}

function tablink(string $tab, string $status, string $label, ?int $n = null): string
{
    $active = ($_GET['tab'] ?? 'anfragen') === $tab && ($_GET['status'] ?? 'offen') === $status;
    return '<a class="pill' . ($active ? ' active' : '') . '" href="/admin.php?' . e(http_build_query(['tab' => $tab, 'status' => $status])) . '">' . e($label) . ($n !== null ? ' <b>' . $n . '</b>' : '') . '</a>';
}

page_head('Verwaltung', 'admin');
?>
<section class="section">
  <div class="wrap wide">
    <h1 class="page-title">Verwaltung</h1>
    <div class="stats">
      <div><b><?= array_sum($stats) ?></b><span>Anmeldungen</span></div>
      <div><b><?= $stats['offen'] ?? 0 ?></b><span>offen</span></div>
      <div><b><?= $stats['bestaetigt'] ?? 0 ?></b><span>bestätigt</span></div>
      <div><b><?= $fbStats['offen'] ?? 0 ?></b><span>Feedback offen</span></div>
      <div><b><?= $fbStats['belohnt'] ?? 0 ?></b><span>belohnt</span></div>
      <div><b><?= $downloads ?></b><span>Downloads</span></div>
    </div>

    <div class="tabs">
      <div>
        <strong>Anfragen:</strong>
        <?= tablink('anfragen', 'offen', 'Offen', $stats['offen'] ?? 0) ?>
        <?= tablink('anfragen', 'bestaetigt', 'Bestätigt', $stats['bestaetigt'] ?? 0) ?>
        <?= tablink('anfragen', 'abgelehnt', 'Abgelehnt', $stats['abgelehnt'] ?? 0) ?>
        <?= tablink('anfragen', 'alle', 'Alle') ?>
      </div>
      <div>
        <strong>Feedback:</strong>
        <?= tablink('feedback', 'offen', 'Offen', $fbStats['offen'] ?? 0) ?>
        <?= tablink('feedback', 'belohnt', 'Belohnt', $fbStats['belohnt'] ?? 0) ?>
        <?= tablink('feedback', 'abgelehnt', 'Abgelehnt', $fbStats['abgelehnt'] ?? 0) ?>
        <?= tablink('feedback', 'alle', 'Alle') ?>
      </div>
    </div>
    <form class="searchbar" method="get">
      <input type="hidden" name="tab" value="<?= e($tab) ?>">
      <input type="hidden" name="status" value="<?= e($filter) ?>">
      <input name="suche" value="<?= e($search) ?>" placeholder="Suchen…">
      <button class="btn btn-small" type="submit">Suchen</button>
      <a class="btn btn-small btn-ghost" href="/admin.php?export=csv">Tester als CSV</a>
    </form>

    <?php if ($tab === 'anfragen'): ?>
      <?php if (!$rows): ?>
        <p class="muted">Keine Einträge.</p>
      <?php else: ?>
      <form method="post" id="bulk">
        <?= csrf_field() ?>
        <input type="hidden" name="action" value="user_status">
        <div class="bulkbar">
          <label class="check"><input type="checkbox" data-check-all> Alle markieren</label>
          <button class="btn btn-small" name="new_status" value="bestaetigt">Markierte bestätigen</button>
          <button class="btn btn-small btn-ghost" name="new_status" value="abgelehnt">Markierte ablehnen</button>
        </div>
      </form>
      <div class="table-wrap">
      <table class="table admin-table">
        <thead><tr><th></th><th>Fahrer</th><th>Angaben</th><th>Status</th><th>Aktion</th></tr></thead>
        <tbody>
        <?php foreach ($rows as $r): ?>
          <tr>
            <td><input type="checkbox" name="ids[]" value="<?= (int)$r['id'] ?>" form="bulk"></td>
            <td><strong><?= e($r['username']) ?></strong><div class="small muted"><?= e($r['email']) ?></div><div class="small muted"><?= e(de_time($r['created_at'])) ?></div></td>
            <td class="small">
              <?= e(CONTROLLER[$r['controller']] ?? '') ?><?= $r['discord'] !== '' ? ' · Discord: ' . e($r['discord']) : '' ?>
              <?php if ($r['motivation']): ?><div class="quote"><?= nl2br(e($r['motivation'])) ?></div><?php endif; ?>
              <?php if ($r['downloads']): ?><div class="muted">Downloads: <?= (int)$r['downloads'] ?></div><?php endif; ?>
            </td>
            <td><?= badge(ALPHA_STATUS, $r['alpha_status']) ?><?php if ($r['decided_at']): ?><div class="small muted"><?= e(de_time($r['decided_at'])) ?></div><?php endif; ?></td>
            <td>
              <form method="post" class="row-actions">
                <?= csrf_field() ?>
                <input type="hidden" name="action" value="user_status">
                <input type="hidden" name="id" value="<?= (int)$r['id'] ?>">
                <input name="note" value="<?= e($r['admin_note']) ?>" placeholder="Nachricht an Nutzer (optional)" maxlength="255">
                <div>
                  <?php if ($r['alpha_status'] !== 'bestaetigt'): ?><button class="btn btn-small" name="new_status" value="bestaetigt">Bestätigen</button><?php endif; ?>
                  <?php if ($r['alpha_status'] !== 'abgelehnt'): ?><button class="btn btn-small btn-ghost" name="new_status" value="abgelehnt">Ablehnen</button><?php endif; ?>
                  <?php if ($r['alpha_status'] !== 'offen'): ?><button class="btn btn-small btn-ghost" name="new_status" value="offen">Zurück auf offen</button><?php endif; ?>
                </div>
              </form>
              <form method="post" class="inline">
                <?= csrf_field() ?>
                <input type="hidden" name="action" value="reset_pw">
                <input type="hidden" name="id" value="<?= (int)$r['id'] ?>">
                <button class="linklike small" type="submit">Passwort zurücksetzen</button>
              </form>
            </td>
          </tr>
        <?php endforeach; ?>
        </tbody>
      </table>
      </div>
      <?php endif; ?>

    <?php else: ?>
      <?php if (!$rows): ?>
        <p class="muted">Kein Feedback in dieser Ansicht.</p>
      <?php endif; ?>
      <?php foreach ($rows as $f): ?>
        <article class="card fb-card">
          <header>
            <span class="tag"><?= e(FEEDBACK_KATEGORIEN[$f['category']] ?? $f['category']) ?></span>
            <h3>#<?= (int)$f['id'] ?> <?= e($f['title']) ?></h3>
            <?= badge(FEEDBACK_STATUS, $f['status']) ?>
          </header>
          <p class="small muted">von <strong><?= e($f['username']) ?></strong> am <?= e(de_time($f['created_at'])) ?></p>
          <div class="fb-body"><?= nl2br(e($f['body'])) ?></div>
          <form method="post" class="fb-actions">
            <?= csrf_field() ?>
            <input type="hidden" name="action" value="feedback">
            <input type="hidden" name="id" value="<?= (int)$f['id'] ?>">
            <input name="reward" value="<?= e($f['reward']) ?>" placeholder="Belohnung, z. B. Skin „Fieberrot“" maxlength="120">
            <input name="reply" value="<?= e($f['admin_reply']) ?>" placeholder="Antwort an den Nutzer (optional)" maxlength="500">
            <div>
              <button class="btn btn-small" name="new_status" value="belohnt">Freigeben + belohnen</button>
              <button class="btn btn-small btn-ghost" name="new_status" value="abgelehnt">Nicht freigeben</button>
              <?php if ($f['status'] !== 'offen'): ?><button class="btn btn-small btn-ghost" name="new_status" value="offen">Zurück auf offen</button><?php endif; ?>
            </div>
          </form>
        </article>
      <?php endforeach; ?>
    <?php endif; ?>
  </div>
</section>
<?php page_foot();
