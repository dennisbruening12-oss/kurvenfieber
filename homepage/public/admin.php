<?php
declare(strict_types=1);
require __DIR__ . '/../app/bootstrap.php';
require __DIR__ . '/../app/layout.php';
require __DIR__ . '/../app/game_profile.php';
require __DIR__ . '/../app/twitch.php';
require __DIR__ . '/../app/auto_freigabe.php';
require __DIR__ . '/../app/players.php';

$admin = require_admin();
$tab = in_array($_GET['tab'] ?? '', ['feedback', 'spieler'], true) ? $_GET['tab'] : 'anfragen';
$filter = (string)($_GET['status'] ?? ($tab === 'spieler' ? 'alle' : 'offen'));
$search = trim((string)($_GET['suche'] ?? ''));

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    require_post_csrf();
    $action = (string)($_POST['action'] ?? '');
    if ($action === 'user_status' && isset($_POST['early'])) {
        $action = 'early_access';   // Knopf "Markierten Vorab-Zugang geben" in der Sammelleiste
    }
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

    // Vorab-Zugang (Freunde): Download + Launcher-Updates schon vor dem Start der Closed Alpha.
    // Wer Vorab-Zugang bekommt, wird dabei auch bestätigt.
    if ($action === 'early_access') {
        $ids = array_map('intval', (array)($_POST['ids'] ?? []));
        if (isset($_POST['id'])) {
            $ids[] = (int)$_POST['id'];
        }
        $on = ($_POST['early'] ?? '') === '1' ? 1 : 0;
        foreach (array_unique($ids) as $id) {
            if ($on) {
                q("UPDATE users SET early_access = 1, alpha_status = 'bestaetigt', decided_at = COALESCE(decided_at, ?) WHERE id = ? AND role <> 'admin'", [now_utc(), $id]);
            } else {
                q("UPDATE users SET early_access = 0 WHERE id = ? AND role <> 'admin'", [$id]);
            }
        }
        if ($ids) {
            flash('ok', count(array_unique($ids)) . ' Konto/Konten: Vorab-Zugang ' . ($on ? 'gegeben (Download ab sofort).' : 'entzogen (Download ab Start der Closed Alpha).'));
        }
        redirect($back);
    }

    // Auto-Modus: neue Anmeldungen werden sofort bestätigt.
    if ($action === 'auto_start') {
        $dauer = (string)($_POST['dauer'] ?? '');
        if (!isset(AUTO_DAUER[$dauer])) {
            flash('error', 'Auto-Modus: unbekannte Dauer.');
            redirect($back);
        }
        auto_approve_start($dauer);
        $n = isset($_POST['offene']) ? approve_all_open() : 0;
        flash('ok', 'Auto-Modus ist an: Neue Anmeldungen werden sofort bestätigt.' . ($n ? ' ' . $n . ' wartende Anfrage(n) bestätigt.' : ''));
        redirect($back);
    }

    if ($action === 'auto_stop') {
        auto_approve_stop();
        flash('ok', 'Auto-Modus ist aus: Neue Anmeldungen warten wieder auf deine Bestätigung.');
        redirect($back);
    }

    if ($action === 'twitch') {
        $ch = trim((string)($_POST['channel'] ?? ''));
        // Auch ganze Links annehmen: https://www.twitch.tv/name -> name
        if (preg_match('#twitch\.tv/([A-Za-z0-9_]+)#', $ch, $m)) {
            $ch = $m[1];
        }
        $ch = strtolower($ch);
        $mode = (string)($_POST['mode'] ?? 'auto');
        if ($ch !== '' && !preg_match('/^[a-z0-9_]{3,25}$/', $ch)) {
            flash('error', 'Twitch-Kanal: bitte den Namen aus der Adresse eingeben, z. B. twitch.tv/NAME.');
        } elseif (!isset(TWITCH_MODES[$mode])) {
            flash('error', 'Unbekannter Modus.');
        } else {
            set_setting('twitch_channel', $ch);
            set_setting('twitch_mode', $mode);
            @unlink(sys_get_temp_dir() . '/kf_twitch_' . md5($ch) . '.json');
            flash('ok', 'Twitch-Einstellung gespeichert.');
        }
        redirect($back);
    }

    if ($action === 'stream_add') {
        $date = (string)($_POST['date'] ?? '');
        $time = (string)($_POST['time'] ?? '');
        $title = trim((string)($_POST['title'] ?? ''));
        $info = trim((string)($_POST['info'] ?? ''));
        $dt = DateTimeImmutable::createFromFormat('Y-m-d H:i', $date . ' ' . $time, new DateTimeZone(cfg('timezone', 'Europe/Berlin')));
        if (!$dt || str_len($title) < 2 || str_len($title) > 120 || str_len($info) > 500) {
            flash('error', 'Geplanter Stream: Datum, Uhrzeit und Titel (2 bis 120 Zeichen) ausfüllen, Hinweis höchstens 500 Zeichen.');
        } else {
            q('INSERT INTO streams (start_at, title, info) VALUES (?, ?, ?)', [$dt->setTimezone(new DateTimeZone('UTC'))->format('Y-m-d H:i:s'), $title, $info]);
            flash('ok', 'Stream am ' . $dt->format('d.m.Y') . ' um ' . $dt->format('H:i') . ' Uhr eingetragen. Er wird an dem Tag auf der Startseite angekündigt.');
        }
        redirect($back);
    }

    if ($action === 'stream_del') {
        q('DELETE FROM streams WHERE id = ?', [(int)($_POST['id'] ?? 0)]);
        flash('ok', 'Geplanter Stream gelöscht.');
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
        $f = q('SELECT * FROM feedback WHERE id = ?', [$id])->fetch();
        $reply = mb_substr(trim((string)($_POST['reply'] ?? '')), 0, 500);
        if ($f && !empty($f['claimed_at'])) {
            // schon abgeholt: Belohnung bleibt, nur der Kommentar lässt sich noch ändern
            q('UPDATE feedback SET admin_reply = ? WHERE id = ?', [$reply, $id]);
            flash('ok', 'Feedback #' . $id . ': Kommentar gespeichert (Belohnung wurde schon abgeholt).');
        } elseif ($f && isset(FEEDBACK_STATUS[$new])) {
            $fields = ['reward_kind' => '', 'reward_amount' => 0, 'reward_item' => '', 'reward_veh' => ''];
            $text = '';
            if ($new === 'belohnt') {
                $r = reward_build((string)($_POST['reward_kind'] ?? ''), (int)($_POST['reward_amount'] ?? 0),
                    (string)($_POST['reward_item'] ?? ''), (string)($_POST['reward_veh'] ?? ''));
                if (is_string($r)) {
                    flash('error', 'Feedback #' . $id . ': ' . $r);
                    redirect($back . '#fb' . $id);
                }
                [$fields, $text] = $r;
            }
            q('UPDATE feedback SET status = ?, reward = ?, reward_kind = ?, reward_amount = ?, reward_item = ?, reward_veh = ?, admin_reply = ?, decided_at = ? WHERE id = ?',
                [$new, $text, $fields['reward_kind'], $fields['reward_amount'], $fields['reward_item'], $fields['reward_veh'], $reply, now_utc(), $id]);
            flash('ok', 'Feedback #' . $id . ': ' . FEEDBACK_STATUS[$new][0] . ($text !== '' ? ' (' . $text . ', im Spiel abholbar)' : '') . '.');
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

$players = players_all();
$online = count(players_filter($players, 'online', ''));

$where = [];
$params = [];
if ($tab === 'spieler') {
    $rows = players_filter($players, $filter, $search);
} elseif ($tab === 'anfragen') {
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
    $active = $GLOBALS['tab'] === $tab && $GLOBALS['filter'] === $status;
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
      <div><b><?= $online ?></b><span>gerade online</span></div>
    </div>

    <?php $autoOn = auto_approve_active(); $offen = $stats['offen'] ?? 0; ?>
    <form method="post" class="card twitch-card">
      <?= csrf_field() ?>
      <strong>Auto-Modus für Anmeldungen <?= $autoOn ? '<span class="badge badge-ok">AN</span>' : '<span class="badge badge-warte">AUS</span>' ?></strong>
      <?php if ($autoOn): ?>
        <span class="small">Neue Anmeldungen werden sofort bestätigt, <?= auto_approve_until() ? 'bis ' . e(de_time(gmdate('Y-m-d H:i:s', auto_approve_until()))) : 'bis du ausschaltest' ?>.</span>
        <button class="btn btn-small" name="action" value="auto_stop">Ausschalten</button>
      <?php else: ?>
        <label>Dauer <select name="dauer">
          <?php foreach (AUTO_DAUER as $k => $t): ?><option value="<?= e((string)$k) ?>"><?= e($t) ?></option><?php endforeach; ?>
        </select></label>
        <?php if ($offen): ?><label class="check"><input type="checkbox" name="offene" value="1" checked> Auch die <?= $offen ?> wartenden Anfragen bestätigen</label><?php endif; ?>
        <button class="btn btn-small" name="action" value="auto_start">Einschalten</button>
        <span class="small muted">Solange er an ist, wird jede neue Anmeldung sofort bestätigt.</span>
      <?php endif; ?>
    </form>

    <?php $twLive = twitch_is_live(); ?>
    <form method="post" class="card twitch-card">
      <?= csrf_field() ?>
      <input type="hidden" name="action" value="twitch">
      <strong>Twitch-Live-Hinweis</strong>
      <label>Kanal <input name="channel" value="<?= e(twitch_channel()) ?>" placeholder="Name aus twitch.tv/NAME" maxlength="80"></label>
      <label>Anzeigen <select name="mode">
        <?php foreach (TWITCH_MODES as $k => $t): ?><option value="<?= e($k) ?>"<?= twitch_mode() === $k ? ' selected' : '' ?>><?= e($t) ?></option><?php endforeach; ?>
      </select></label>
      <button class="btn btn-small" type="submit">Speichern</button>
      <span class="small"><?= twitch_channel() === '' ? 'Kein Kanal eingetragen.' : ($twLive ? '🔴 Hinweis wird gerade angezeigt' : 'Hinweis gerade ausgeblendet') ?></span>
    </form>

    <?php $streams = q('SELECT * FROM streams WHERE start_at >= ? ORDER BY start_at ASC LIMIT 20', [gmdate('Y-m-d H:i:s', time() - 4 * 3600)])->fetchAll(); ?>
    <div class="card twitch-card">
      <strong>Geplante Streams</strong>
      <span class="small muted">Werden am jeweiligen Tag oben auf der Seite angekündigt (bis 4 Stunden nach Start). Sobald du live bist, erscheint stattdessen der Live-Hinweis.</span>
      <?php if ($streams): ?>
        <ul class="stream-list">
          <?php foreach ($streams as $st): ?>
            <li>
              <b><?= e(de_time($st['start_at'])) ?></b>
              <span><?= e($st['title']) ?><?= $st['info'] !== '' ? ' – <span class="muted">' . e($st['info']) . '</span>' : '' ?></span>
              <form method="post" class="inline"><?= csrf_field() ?><input type="hidden" name="action" value="stream_del"><input type="hidden" name="id" value="<?= (int)$st['id'] ?>"><button class="linklike small" type="submit">Löschen</button></form>
            </li>
          <?php endforeach; ?>
        </ul>
      <?php endif; ?>
      <form method="post" class="twitch-card stream-form">
        <?= csrf_field() ?>
        <input type="hidden" name="action" value="stream_add">
        <label>Datum <input type="date" name="date" required value="<?= e((new DateTimeImmutable('now', new DateTimeZone(cfg('timezone', 'Europe/Berlin'))))->format('Y-m-d')) ?>"></label>
        <label>Uhrzeit <input type="time" name="time" required value="21:15"></label>
        <label>Titel <input name="title" maxlength="120" required placeholder="z. B. Erstes Kurvenfieber-Rennen"></label>
        <label>Was passiert? <input name="info" maxlength="500" placeholder="z. B. Wir fahren den Hauptstadt-Cup und zeigen die neuen Strecken"></label>
        <button class="btn btn-small" type="submit">Stream eintragen</button>
      </form>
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
      <div>
        <strong>Spieler:</strong>
        <?php foreach (PLAYER_FILTERS as $k => $t): ?><?= tablink('spieler', $k, $t, count(players_filter($players, $k, ''))) ?> <?php endforeach; ?>
      </div>
    </div>
    <form class="searchbar" method="get">
      <input type="hidden" name="tab" value="<?= e($tab) ?>">
      <input type="hidden" name="status" value="<?= e($filter) ?>">
      <input name="suche" value="<?= e($search) ?>" placeholder="Suchen…">
      <button class="btn btn-small" type="submit">Suchen</button>
      <a class="btn btn-small btn-ghost" href="/admin.php?export=csv">Tester als CSV</a>
    </form>

    <?php if ($tab === 'spieler'): ?>
      <p class="small muted">Stand <?= e(de_time(now_utc())) ?> · <a href="/admin.php?<?= e(http_build_query(['tab' => $tab, 'status' => $filter, 'suche' => $search])) ?>">Aktualisieren</a>. Die Spielzeit kommt nach jedem beendeten Rennen vom Spiel und zählt auch Zeit im Menü.</p>
      <?php if (!$rows): ?>
        <p class="muted">Keine Einträge.</p>
      <?php else: ?>
      <div class="table-wrap">
      <table class="table admin-table">
        <thead><tr><th>Fahrer</th><th>Status</th><th>Spielzeit</th><th>Rennen</th><th>Downloads</th><th>Erste Anmeldung im Launcher/Spiel</th></tr></thead>
        <tbody>
        <?php foreach ($rows as $p): ?>
          <tr>
            <td><strong><?= e($p['username']) ?></strong><?= $p['role'] === 'admin' ? ' <span class="small muted">(Admin)</span>' : '' ?><div class="small muted"><?= e($p['email']) ?></div></td>
            <td>
              <?php if ($p['status'] !== 'offline'): ?>
                <span class="badge badge-ok"><?= $p['status'] === 'race' ? 'Im Rennen' : 'Online im Menü' ?></span>
              <?php else: ?>
                Offline<div class="small muted"><?= $p['last_seen'] !== null ? 'zuletzt ' . e(de_time($p['last_seen'])) : 'Spiel nie gestartet' ?></div>
              <?php endif; ?>
            </td>
            <td><?= $p['playtime'] !== null ? e(de_duration($p['playtime'])) : '<span class="muted">noch keine</span>' ?></td>
            <td><?= (int)$p['races'] ?></td>
            <td><?= (int)$p['downloads'] ?><?php if ($p['downloads']): ?><div class="small muted"><?= $p['first_download'] ? 'zuerst ' . e(de_time($p['first_download'])) : 'Datum nicht erfasst' ?></div><?php endif; ?></td>
            <td><?= $p['first_login'] ? e(de_time($p['first_login'])) : '<span class="muted">keine</span>' ?></td>
          </tr>
        <?php endforeach; ?>
        </tbody>
      </table>
      </div>
      <?php endif; ?>

    <?php elseif ($tab === 'anfragen'): ?>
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
          <button class="btn btn-small btn-ghost" name="early" value="1">Markierten Vorab-Zugang geben</button>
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
            <td><?= badge(ALPHA_STATUS, $r['alpha_status']) ?><?php if (!empty($r['early_access'])): ?> <span class="badge badge-ok" title="Darf schon vor dem Start laden">Vorab-Zugang</span><?php endif; ?><?php if ($r['decided_at']): ?><div class="small muted"><?= e(de_time($r['decided_at'])) ?></div><?php endif; ?></td>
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
                <input type="hidden" name="action" value="early_access">
                <input type="hidden" name="id" value="<?= (int)$r['id'] ?>">
                <?php if (empty($r['early_access'])): ?>
                  <button class="linklike small" type="submit" name="early" value="1" title="Download schon vor dem 23.12., 17 Uhr (z. B. Freunde)">Vorab-Zugang geben</button>
                <?php else: ?>
                  <button class="linklike small" type="submit" name="early" value="0">Vorab-Zugang entziehen</button>
                <?php endif; ?>
              </form>
              ·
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
          <?php if (!empty($f['claimed_at'])): ?>
            <p class="fb-claimed">Belohnung <strong><?= e($f['reward']) ?></strong> am <?= e(de_time($f['claimed_at'])) ?> im Spiel abgeholt.</p>
          <?php elseif ($f['status'] === 'belohnt' && $f['reward'] !== ''): ?>
            <p class="fb-claimed wait">Belohnung <strong><?= e($f['reward']) ?></strong> liegt bereit, noch nicht abgeholt.</p>
          <?php endif; ?>
          <form method="post" class="fb-actions fb-reward" id="fb<?= (int)$f['id'] ?>">
            <?= csrf_field() ?>
            <input type="hidden" name="action" value="feedback">
            <input type="hidden" name="id" value="<?= (int)$f['id'] ?>">
            <?php if (empty($f['claimed_at'])): ?>
            <label>Belohnung
              <select name="reward_kind" data-reward-kind>
                <?php foreach (REWARD_KINDS as $k => $rk): ?>
                  <option value="<?= e($k) ?>"<?= ($f['reward_kind'] ?? '') === $k ? ' selected' : '' ?>><?= e($rk[0]) ?></option>
                <?php endforeach; ?>
              </select>
            </label>
            <label data-show="cr box xp lvl">Menge
              <input type="number" name="reward_amount" min="1" max="100000" value="<?= (int)($f['reward_amount'] ?? 0) ?: '' ?>" placeholder="z. B. 500">
            </label>
            <label data-show="banner title skin">Gegenstand
              <select name="reward_item">
                <option value="">bitte wählen</option>
                <?php foreach ([['banner', 'banners', 'Banner'], ['title', 'titles', 'Titel'], ['skin', 'skins', 'Skins']] as [$k, $list, $lbl]): ?>
                  <optgroup label="<?= e($lbl) ?>" data-kind="<?= e($k) ?>">
                    <?php foreach (reward_catalog()[$list] as $it): $v = $k . ':' . $it['id']; ?>
                      <option value="<?= e($v) ?>"<?= ($f['reward_kind'] ?? '') === $k && ($f['reward_item'] ?? '') === $it['id'] ? ' selected' : '' ?>><?= e($it['name'] . (isset($it['kind']) ? ' · ' . $it['kind'] : '') . (isset($it['rarity']) ? ' · ' . $it['rarity'] : '')) ?></option>
                    <?php endforeach; ?>
                  </optgroup>
                <?php endforeach; ?>
              </select>
            </label>
            <label data-show="skin">Fahrzeug
              <select name="reward_veh">
                <option value="*">alle Fahrzeuge</option>
                <?php foreach (reward_catalog()['vehicles'] as $v): ?>
                  <option value="<?= e($v['id']) ?>"<?= ($f['reward_veh'] ?? '') === $v['id'] ? ' selected' : '' ?>><?= e($v['name']) ?></option>
                <?php endforeach; ?>
              </select>
            </label>
            <?php endif; ?>
            <label class="fb-comment">Kommentar an <?= e($f['username']) ?>
              <input name="reply" value="<?= e($f['admin_reply']) ?>" placeholder="z. B. Danke, ist im nächsten Update behoben!" maxlength="500">
            </label>
            <div>
              <?php if (empty($f['claimed_at'])): ?>
              <button class="btn btn-small" name="new_status" value="belohnt">Freigeben + belohnen</button>
              <button class="btn btn-small btn-ghost" name="new_status" value="abgelehnt">Nicht freigeben</button>
              <?php if ($f['status'] !== 'offen'): ?><button class="btn btn-small btn-ghost" name="new_status" value="offen">Zurück auf offen</button><?php endif; ?>
              <?php else: ?>
              <button class="btn btn-small btn-ghost" name="new_status" value="kommentar">Kommentar speichern</button>
              <?php endif; ?>
            </div>
          </form>
        </article>
      <?php endforeach; ?>
    <?php endif; ?>
  </div>
</section>
<?php page_foot();
