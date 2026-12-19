<?php
declare(strict_types=1);
require __DIR__ . '/../app/bootstrap.php';
require __DIR__ . '/../app/layout.php';
require __DIR__ . '/../app/game_profile.php';

$u = require_login();
$errors = [];

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    require_post_csrf();
    $action = (string)($_POST['action'] ?? '');

    if ($action === 'feedback') {
        $cat = (string)($_POST['category'] ?? '');
        $title = trim((string)($_POST['title'] ?? ''));
        $body = trim((string)($_POST['body'] ?? ''));
        $recent = (int)q('SELECT COUNT(*) FROM feedback WHERE user_id = ? AND created_at > ?', [$u['id'], gmdate('Y-m-d H:i:s', time() - 3600)])->fetchColumn();
        if (!isset(FEEDBACK_KATEGORIEN[$cat])) {
            $errors[] = 'Bitte wähle eine Kategorie.';
        }
        if (str_len($title) < 3 || str_len($title) > 120) {
            $errors[] = 'Der Titel braucht 3 bis 120 Zeichen.';
        }
        if (str_len($body) < 10 || str_len($body) > 5000) {
            $errors[] = 'Die Beschreibung braucht 10 bis 5000 Zeichen.';
        }
        if ($recent >= 10) {
            $errors[] = 'Du hast in der letzten Stunde schon 10 Rückmeldungen geschickt. Danke! Bitte versuch es etwas später wieder.';
        }
        if (!$errors) {
            q('INSERT INTO feedback (user_id, category, title, body, created_at) VALUES (?, ?, ?, ?, ?)', [$u['id'], $cat, $title, $body, now_utc()]);
            flash('ok', 'Danke für dein Feedback! Sobald es geprüft ist, siehst du hier den Status.');
            redirect('/konto.php#feedback');
        }
    } elseif ($action === 'profil') {
        $controller = (string)($_POST['controller'] ?? '');
        $discord = trim((string)($_POST['discord'] ?? ''));
        if (!isset(CONTROLLER[$controller])) {
            $errors[] = 'Bitte wähle aus, womit du spielst.';
        }
        if (str_len($discord) > 40) {
            $errors[] = 'Discord-Name ist zu lang.';
        }
        if (!$errors) {
            q('UPDATE users SET controller = ?, discord = ? WHERE id = ?', [$controller, $discord, $u['id']]);
            flash('ok', 'Profil gespeichert.');
            redirect('/konto.php#profil');
        }
    } elseif ($action === 'spielprofil') {
        $name = trim((string)($_POST['username'] ?? ''));
        if ($name !== '' && $name !== $u['username']) {
            $er = gp_rename((int)$u['id'], $name);
            if ($er) {
                $errors[] = $er;
            }
        }
        $bn = (string)($_POST['banner'] ?? '');
        $in = ['title' => (string)($_POST['title'] ?? 'neuling')];
        if (str_starts_with($bn, 'bn_')) {
            $in['banner_id'] = $bn;
        } elseif (preg_match('/^([0-9a-f]{6})_(\d)$/', $bn, $mm)) {
            $in['banner_id'] = '';
            $in['banner'] = $mm[1];
            $in['banner_style'] = (int)$mm[2];
        }
        $errors = array_merge($errors, gp_save((int)$u['id'], $in));
        if (!$errors) {
            flash('ok', 'Spielprofil gespeichert. Im Spiel gilt es beim nächsten Abgleich (Start oder Profil öffnen).');
            redirect('/konto.php#spielprofil');
        }
    } elseif ($action === 'bild') {
        if (isset($_POST['entfernen'])) {
            gp_remove_avatar((int)$u['id']);
            flash('ok', 'Profilbild entfernt.');
            redirect('/konto.php#spielprofil');
        }
        $f = $_FILES['bild'] ?? null;
        if (!$f || ($f['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_OK || !is_uploaded_file($f['tmp_name'])) {
            $errors[] = 'Bitte ein Bild auswählen (max. 2 MB).';
        } else {
            $er = gp_store_avatar((int)$u['id'], (string)file_get_contents($f['tmp_name']));
            if ($er) {
                $errors[] = $er;
            } else {
                flash('ok', 'Profilbild gespeichert.');
                redirect('/konto.php#spielprofil');
            }
        }
    } elseif ($action === 'passwort') {
        $old = (string)($_POST['old'] ?? '');
        $new = (string)($_POST['new'] ?? '');
        if (!password_verify($old, $u['password_hash'])) {
            $errors[] = 'Das aktuelle Passwort stimmt nicht.';
        } elseif (strlen($new) < 10) {
            $errors[] = 'Das neue Passwort muss mindestens 10 Zeichen lang sein.';
        } elseif ($new !== (string)($_POST['new2'] ?? '')) {
            $errors[] = 'Die neuen Passwörter stimmen nicht überein.';
        }
        if (!$errors) {
            q('UPDATE users SET password_hash = ? WHERE id = ?', [password_hash($new, PASSWORD_DEFAULT), $u['id']]);
            session_regenerate_id(true);
            flash('ok', 'Passwort geändert.');
            redirect('/konto.php#profil');
        }
    } elseif ($action === 'loeschen') {
        if ($u['role'] === 'admin') {
            $errors[] = 'Admin-Konten können nicht über die Seite gelöscht werden.';
        } elseif (!password_verify((string)($_POST['pw'] ?? ''), $u['password_hash'])) {
            $errors[] = 'Zum Löschen bitte dein Passwort eingeben.';
        } else {
            q('DELETE FROM feedback WHERE user_id = ?', [$u['id']]);
            q('DELETE FROM users WHERE id = ?', [$u['id']]);
            $_SESSION = [];
            session_regenerate_id(true);
            flash('info', 'Dein Konto und alle deine Daten wurden gelöscht.');
            redirect('/');
        }
    }
}

$u = q('SELECT * FROM users WHERE id = ?', [$u['id']])->fetch();
$gp = gp_get((int)$u['id']);
$gpj = gp_json($u);
$ownedBanners = json_decode((string)$gp['banners_owned'], true) ?: [];
$ownedTitles = json_decode((string)$gp['titles_owned'], true) ?: ['neuling'];
$bnCur = $gp['banner_id'] !== '' ? $gp['banner_id'] : ($gp['banner'] . '_' . (int)$gp['banner_style']);
$bnC1 = $gp['banner_id'] !== '' ? (GAME_BANNERS[$gp['banner_id']]['c1'] ?? 'ff6a1f') : $gp['banner'];
$bnC2 = $gp['banner_id'] !== '' ? (GAME_BANNERS[$gp['banner_id']]['c2'] ?? $bnC1) : $gp['banner'];
$feedback = q('SELECT * FROM feedback WHERE user_id = ? ORDER BY created_at DESC', [$u['id']])->fetchAll();
$rewards = array_filter($feedback, fn($f) => $f['status'] === 'belohnt');
$released = is_released();
$status = $u['alpha_status'];

page_head('Mein Konto');
?>
<section class="section">
  <div class="wrap">
    <h1 class="page-title">Hallo, <span class="hot"><?= e($u['username']) ?></span></h1>
    <?php if ($errors): ?>
      <div class="errors"><?php foreach ($errors as $er): ?><p><?= e($er) ?></p><?php endforeach; ?></div>
    <?php endif; ?>

    <div class="grid2">
      <div class="card status-card status-<?= e($status) ?>">
        <h2>Closed Alpha</h2>
        <p class="status-line">Status deiner Anmeldung: <?= badge(ALPHA_STATUS, $status) ?></p>
        <?php if ($status === 'offen'): ?>
          <p>Deine Anmeldung ist am <?= e(de_time($u['created_at'])) ?> eingegangen. Wir schalten Tester nach und nach frei, schau einfach später wieder vorbei.</p>
        <?php elseif ($status === 'bestaetigt'): ?>
          <?php if ($released || $u['role'] === 'admin'): ?>
            <p>Du bist dabei! Hier kannst du das Spiel herunterladen.</p>
            <a class="btn btn-big" href="/download.php">Kurvenfieber herunterladen</a>
            <p class="small muted">Zip entpacken und <code>Kurvenfieber.exe</code> starten. Windows warnt evtl. beim ersten Start ("Weitere Informationen" → "Trotzdem ausführen"), weil das Spiel noch nicht signiert ist.</p>
            <?php if (!$released): ?><p class="small muted">(Als Admin siehst du den Download schon vor dem Start.)</p><?php endif; ?>
          <?php else: ?>
            <p>Du bist dabei! Der Download erscheint hier am <strong>23.12.2026 um 17:00 Uhr</strong>.</p>
            <div class="countdown countdown-small" data-target="<?= release_ts() * 1000 ?>">
              <div><span data-unit="d">–</span><small>Tage</small></div>
              <div><span data-unit="h">–</span><small>Std</small></div>
              <div><span data-unit="m">–</span><small>Min</small></div>
              <div><span data-unit="s">–</span><small>Sek</small></div>
            </div>
          <?php endif; ?>
        <?php else: ?>
          <p>Leider hat es diesmal nicht geklappt. Für spätere Testphasen bleibt dein Konto bestehen.</p>
        <?php endif; ?>
        <?php if ($u['admin_note'] !== ''): ?>
          <p class="admin-note"><strong>Nachricht vom Team:</strong> <?= e($u['admin_note']) ?></p>
        <?php endif; ?>
        <p class="small muted">Ranked bleibt in der Closed Alpha geschlossen.</p>
      </div>

      <div class="card">
        <h2>Deine Belohnungen</h2>
        <?php if (!$rewards): ?>
          <p class="muted">Noch keine. Gib Feedback zum Spiel, für freigegebene Rückmeldungen gibt es Belohnungen im Spiel.</p>
        <?php else: ?>
          <ul class="rewards">
            <?php foreach ($rewards as $f): ?>
              <li><strong><?= e($f['reward'] !== '' ? $f['reward'] : 'Belohnung im Spiel') ?></strong><span>für „<?= e($f['title']) ?>“</span></li>
            <?php endforeach; ?>
          </ul>
          <p class="small muted">Belohnungen werden deinem Fahrernamen im Spiel gutgeschrieben.</p>
        <?php endif; ?>
      </div>
    </div>

    <div class="card" id="feedback">
      <h2>Feedback geben</h2>
      <p class="muted">Bugs, Ideen, Lob oder Kritik: alles hilft. Je genauer (Strecke, Runde, was ist passiert), desto besser.</p>
      <form method="post" class="feedback-form">
        <?= csrf_field() ?>
        <input type="hidden" name="action" value="feedback">
        <div class="row2">
          <label>Kategorie
            <select name="category" required>
              <option value="">Bitte wählen</option>
              <?php foreach (FEEDBACK_KATEGORIEN as $k => $t): ?><option value="<?= e($k) ?>"><?= e($t) ?></option><?php endforeach; ?>
            </select>
          </label>
          <label>Titel
            <input name="title" maxlength="120" required placeholder="z. B. Hafen: Kran schiebt mich durch die Wand">
          </label>
        </div>
        <label>Beschreibung
          <textarea name="body" rows="5" maxlength="5000" required placeholder="Was ist passiert? Wo genau? Kannst du es wiederholen?"></textarea>
        </label>
        <button class="btn" type="submit">Feedback senden</button>
      </form>

      <?php if ($feedback): ?>
        <h3>Deine Rückmeldungen</h3>
        <div class="table-wrap">
        <table class="table">
          <thead><tr><th>Datum</th><th>Kategorie</th><th>Titel</th><th>Status</th></tr></thead>
          <tbody>
          <?php foreach ($feedback as $f): ?>
            <tr>
              <td><?= e(de_time($f['created_at'])) ?></td>
              <td><?= e(FEEDBACK_KATEGORIEN[$f['category']] ?? $f['category']) ?></td>
              <td><?= e($f['title']) ?><?php if ($f['admin_reply'] !== ''): ?><div class="reply">Antwort: <?= e($f['admin_reply']) ?></div><?php endif; ?></td>
              <td><?= badge(FEEDBACK_STATUS, $f['status']) ?><?php if ($f['status'] === 'belohnt' && $f['reward'] !== ''): ?><div class="small"><?= e($f['reward']) ?></div><?php endif; ?></td>
            </tr>
          <?php endforeach; ?>
          </tbody>
        </table>
        </div>
      <?php endif; ?>
    </div>

    <div class="card" id="spielprofil">
      <h2>Spielprofil</h2>
      <p class="muted">Gilt im Spiel und hier gleich. Im Spiel unter <em>Einstellungen → Konto</em> mit diesem Konto anmelden.</p>
      <div class="gp-banner" data-c1="#<?= e($bnC1) ?>" data-c2="#<?= e($bnC2) ?>">
        <div class="gp-pic"><?php if ($gpj['pic'] !== ''): ?><img src="<?= e($gpj['pic']) ?>" alt="" width="96" height="96"><?php else: ?><span><?= e(mb_strtoupper(mb_substr($u['username'], 0, 1))) ?></span><?php endif; ?></div>
        <div><small><?= e(mb_strtoupper(GAME_TITLES[$gp['title']] ?? 'Neuling')) ?></small><strong><?= e($u['username']) ?></strong></div>
      </div>
      <div class="grid2">
        <form method="post">
          <?= csrf_field() ?>
          <input type="hidden" name="action" value="spielprofil">
          <label>Fahrername <input name="username" value="<?= e($u['username']) ?>" maxlength="20" required></label>
          <label>Banner
            <select name="banner">
              <?php if ($ownedBanners): ?><optgroup label="Besondere Banner">
                <?php foreach ($ownedBanners as $b): if (!isset(GAME_BANNERS[$b])) continue; ?><option value="<?= e($b) ?>"<?= $bnCur === $b ? ' selected' : '' ?>><?= e(GAME_BANNERS[$b]['name']) ?></option><?php endforeach; ?>
              </optgroup><?php endif; ?>
              <optgroup label="Farbe und Muster">
                <?php foreach (GAME_BANNER_STYLES as $si => $sn): foreach (GAME_BANNER_COLORS as $c): $k = $c . '_' . $si; ?><option value="<?= e($k) ?>"<?= $bnCur === $k ? ' selected' : '' ?>><?= e($sn) ?> · #<?= e($c) ?></option><?php endforeach; endforeach; ?>
              </optgroup>
            </select>
          </label>
          <label>Titel
            <select name="title">
              <?php foreach ($ownedTitles as $t): if (!isset(GAME_TITLES[$t])) continue; ?><option value="<?= e($t) ?>"<?= $gp['title'] === $t ? ' selected' : '' ?>><?= e(GAME_TITLES[$t]) ?></option><?php endforeach; ?>
            </select>
          </label>
          <p class="small muted">Neue Banner und Titel schaltest du im Spiel frei (Fieber-Boxen, Shop, Story, Turniere).</p>
          <button class="btn" type="submit">Speichern</button>
        </form>
        <form method="post" enctype="multipart/form-data">
          <?= csrf_field() ?>
          <input type="hidden" name="action" value="bild">
          <label>Profilbild (PNG, JPG oder WEBP, max. 2 MB)
            <input type="file" name="bild" accept="image/png,image/jpeg,image/webp">
          </label>
          <p class="small muted">Wird quadratisch zugeschnitten. Bitte nur Bilder, an denen du die Rechte hast.</p>
          <button class="btn" type="submit">Bild hochladen</button>
          <?php if ($gpj['pic'] !== ''): ?><button class="btn btn-ghost" type="submit" name="entfernen" value="1" formnovalidate>Bild entfernen</button><?php endif; ?>
        </form>
      </div>
    </div>

    <div class="grid2" id="profil">
      <div class="card">
        <h2>Profil</h2>
        <p><span class="muted">Fahrername:</span> <?= e($u['username']) ?><br><span class="muted">E-Mail:</span> <?= e($u['email']) ?><br><span class="muted">Dabei seit:</span> <?= e(de_time($u['created_at'])) ?></p>
        <form method="post">
          <?= csrf_field() ?>
          <input type="hidden" name="action" value="profil">
          <label>Womit spielst du?
            <select name="controller">
              <?php foreach (CONTROLLER as $k => $t): ?><option value="<?= e($k) ?>"<?= $u['controller'] === $k ? ' selected' : '' ?>><?= e($t) ?></option><?php endforeach; ?>
            </select>
          </label>
          <label>Discord-Name
            <input name="discord" value="<?= e($u['discord']) ?>" maxlength="40">
          </label>
          <button class="btn" type="submit">Speichern</button>
        </form>
      </div>
      <div class="card">
        <h2>Passwort ändern</h2>
        <form method="post">
          <?= csrf_field() ?>
          <input type="hidden" name="action" value="passwort">
          <label>Aktuelles Passwort <input type="password" name="old" required autocomplete="current-password"></label>
          <label>Neues Passwort <input type="password" name="new" minlength="10" required autocomplete="new-password"></label>
          <label>Neues Passwort wiederholen <input type="password" name="new2" minlength="10" required autocomplete="new-password"></label>
          <button class="btn" type="submit">Passwort ändern</button>
        </form>
        <?php if ($u['role'] !== 'admin'): ?>
        <details class="danger">
          <summary>Konto löschen</summary>
          <form method="post">
            <?= csrf_field() ?>
            <input type="hidden" name="action" value="loeschen">
            <p class="small">Löscht dein Konto, deine Anmeldung und dein Feedback endgültig.</p>
            <label>Passwort zur Bestätigung <input type="password" name="pw" required autocomplete="current-password"></label>
            <button class="btn btn-danger" type="submit">Konto endgültig löschen</button>
          </form>
        </details>
        <?php endif; ?>
      </div>
    </div>
  </div>
</section>
<?php page_foot();
