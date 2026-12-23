<?php
declare(strict_types=1);
require __DIR__ . '/../app/bootstrap.php';
require __DIR__ . '/../app/layout.php';
require __DIR__ . '/../app/game_profile.php';
require __DIR__ . '/../app/social.php';

$u = require_login();
$errors = [];

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    require_post_csrf();
    $action = (string)($_POST['action'] ?? '');

    if ($action === 'feedback') {
        $cat = (string)($_POST['category'] ?? '');
        $title = trim((string)($_POST['title'] ?? ''));
        $body = trim((string)($_POST['body'] ?? ''));
        $errors = array_merge($errors, fb_check((int)$u['id'], $cat, $title, $body));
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
    } elseif (str_starts_with($action, 'freund_')) {
        // Freundesliste (gleiche Daten wie im Spiel)
        [$err, $msg] = friends_action((int)$u['id'], substr($action, 7), $_POST);
        if ($err) {
            $errors[] = $err;
        } else {
            flash('ok', $msg);
            redirect('/konto.php#freunde');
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
            friends_delete_user((int)$u['id']);
            @unlink(avatar_file((int)$u['id']));   // Profilbild liegt als Datei, nicht in der Datenbank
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
$fr = friends_json((int)$u['id']);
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
          <?php if (can_download($u)): ?>
            <p>Du bist dabei! Hier bekommst du das Setup mit Launcher. Der Launcher installiert Kurvenfieber und hält es automatisch aktuell, du musst nie wieder etwas neu herunterladen.</p>
            <a class="btn btn-big" href="/download.php">Kurvenfieber herunterladen</a>
            <ol class="small muted install-steps">
              <li><code>Kurvenfieber_Setup.exe</code> starten.</li>
              <li>Windows zeigt evtl. „Der Computer wurde durch Windows geschützt“, weil das Spiel noch nicht signiert ist: auf <strong>Weitere Informationen</strong> und dann <strong>Trotzdem ausführen</strong> klicken.</li>
              <li><strong>Installieren</strong> klicken und mit deinem Kurvenfieber-Konto anmelden. Der Launcher lädt das Spiel (ca. 650 MB) und startet es mit <strong>Spielen</strong>.</li>
            </ol>
            <?php if (!$released): ?><p class="small muted">(Du hast Vorab-Zugang und kannst schon vor dem Start am 23.12. um 17 Uhr spielen.)</p><?php endif; ?>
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
              <li><strong><?= e($f['reward'] !== '' ? $f['reward'] : 'Belohnung im Spiel') ?></strong><span>für „<?= e($f['title']) ?>“<?php if (($f['reward_kind'] ?? '') !== ''): ?> · <?= !empty($f['claimed_at']) ? 'abgeholt' : 'im Spiel unter Feedback abholen' ?><?php endif; ?></span></li>
            <?php endforeach; ?>
          </ul>
          <p class="small muted">Belohnungen werden deinem Fahrernamen im Spiel gutgeschrieben.</p>
        <?php endif; ?>
      </div>
    </div>

    <div class="card" id="freunde">
      <h2>Freunde<?php if ($fr['requests']): ?> <span class="count-dot"><?= count($fr['requests']) ?></span><?php endif; ?></h2>
      <p class="muted">Gleiche Liste wie im Spiel (<em>Online → Freunde</em>). Freunde, die online sind, lädst du im Spiel mit einem Knopfdruck in deinen Raum oder deine Party ein.</p>
      <form method="post" class="inline-form">
        <?= csrf_field() ?>
        <input type="hidden" name="action" value="freund_request">
        <label>Fahrername <input name="name" maxlength="20" required placeholder="z. B. TurboTom"></label>
        <button class="btn" type="submit">Anfrage senden</button>
      </form>
      <?php if ($fr['requests']): ?>
        <h3>Anfragen an dich</h3>
        <ul class="friend-list">
          <?php foreach ($fr['requests'] as $r): ?>
            <li><strong><?= e($r['from']) ?></strong> möchte dein Freund sein
              <span class="friend-actions">
                <form method="post"><?= csrf_field() ?><input type="hidden" name="action" value="freund_accept"><input type="hidden" name="id" value="<?= (int)$r['id'] ?>"><button class="btn btn-small" type="submit">Annehmen</button></form>
                <form method="post"><?= csrf_field() ?><input type="hidden" name="action" value="freund_decline"><input type="hidden" name="id" value="<?= (int)$r['id'] ?>"><button class="btn btn-ghost btn-small" type="submit">Ablehnen</button></form>
              </span>
            </li>
          <?php endforeach; ?>
        </ul>
      <?php endif; ?>
      <h3>Deine Freunde (<?= count($fr['list']) ?>)</h3>
      <?php if (!$fr['list']): ?>
        <p class="muted">Noch keine. Schick eine Anfrage per Fahrername oder im Spiel direkt aus der Lobby.</p>
      <?php else: ?>
        <ul class="friend-list">
          <?php foreach ($fr['list'] as $f): ?>
            <li><span class="dot dot-<?= e($f['state']) ?>"></span><strong><?= e($f['name']) ?></strong>
              <span class="small muted"><?= $f['state'] === 'menu' ? 'online im Menü' : ($f['state'] === 'race' ? 'fährt gerade' : ($f['seen'] !== '' ? 'zuletzt ' . e(de_time($f['seen'])) : 'offline')) ?></span>
              <span class="friend-actions">
                <form method="post" onsubmit="return confirm('<?= e($f['name']) ?> aus der Freundesliste entfernen?')"><?= csrf_field() ?><input type="hidden" name="action" value="freund_remove"><input type="hidden" name="name" value="<?= e($f['name']) ?>"><button class="btn btn-ghost btn-small" type="submit">Entfernen</button></form>
              </span>
            </li>
          <?php endforeach; ?>
        </ul>
      <?php endif; ?>
      <?php if ($fr['sent']): ?>
        <h3>Deine offenen Anfragen</h3>
        <ul class="friend-list">
          <?php foreach ($fr['sent'] as $r): ?>
            <li><strong><?= e($r['to']) ?></strong> <span class="small muted">wartet auf Antwort</span>
              <span class="friend-actions">
                <form method="post"><?= csrf_field() ?><input type="hidden" name="action" value="freund_withdraw"><input type="hidden" name="id" value="<?= (int)$r['id'] ?>"><button class="btn btn-ghost btn-small" type="submit">Zurückziehen</button></form>
              </span>
            </li>
          <?php endforeach; ?>
        </ul>
      <?php endif; ?>
      <h3>Gemiedene Spieler</h3>
      <p class="small muted">Wen du meidest, mit dem landest du in Casual-Spielen möglichst nicht mehr im selben Raum (nur wenn sonst kein Raum frei ist). Im Spiel geht das direkt in der Lobby.</p>
      <?php if ($fr['avoid']): ?>
        <ul class="friend-list">
          <?php foreach ($fr['avoid'] as $n): ?>
            <li><strong><?= e($n) ?></strong>
              <span class="friend-actions">
                <form method="post"><?= csrf_field() ?><input type="hidden" name="action" value="freund_unavoid"><input type="hidden" name="name" value="<?= e($n) ?>"><button class="btn btn-ghost btn-small" type="submit">Nicht mehr meiden</button></form>
              </span>
            </li>
          <?php endforeach; ?>
        </ul>
      <?php endif; ?>
      <form method="post" class="inline-form">
        <?= csrf_field() ?>
        <input type="hidden" name="action" value="freund_avoid">
        <label>Fahrername <input name="name" maxlength="20" required></label>
        <button class="btn btn-ghost" type="submit">Meiden</button>
      </form>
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
