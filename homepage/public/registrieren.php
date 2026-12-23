<?php
declare(strict_types=1);
require __DIR__ . '/../app/bootstrap.php';
require __DIR__ . '/../app/layout.php';
require __DIR__ . '/../app/auto_freigabe.php';

if (current_user()) {
    redirect('/konto.php');
}

$errors = [];
$v = ['username' => '', 'email' => '', 'controller' => '', 'discord' => '', 'motivation' => ''];

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    require_post_csrf();
    foreach ($v as $k => $_) {
        $v[$k] = trim((string)($_POST[$k] ?? ''));
    }
    $v['email'] = strtolower($v['email']);
    $pass = (string)($_POST['password'] ?? '');
    $pass2 = (string)($_POST['password2'] ?? '');

    if (!cfg('registration_open', true)) {
        $errors[] = 'Die Registrierung ist gerade geschlossen.';
    }
    // Spam-Falle: unsichtbares Feld muss leer bleiben, Formular nicht in unter 3 Sekunden abgeschickt.
    if (($_POST['website'] ?? '') !== '' || time() - (int)($_SESSION['reg_form_at'] ?? 0) < 3) {
        $errors[] = 'Bitte versuche es noch einmal.';
    }
    if (too_many_attempts('register', 5, 60)) {
        $errors[] = 'Zu viele Registrierungen von deinem Anschluss. Bitte später erneut versuchen.';
    }
    if (!preg_match('/^[A-Za-z0-9ÄÖÜäöüß_.\-]{3,20}$/u', $v['username'])) {
        $errors[] = 'Fahrername: 3 bis 20 Zeichen, nur Buchstaben, Zahlen, Punkt, Minus und Unterstrich.';
    }
    if (!filter_var($v['email'], FILTER_VALIDATE_EMAIL) || strlen($v['email']) > 190) {
        $errors[] = 'Bitte eine gültige E-Mail-Adresse angeben.';
    }
    if (strlen($pass) < 10) {
        $errors[] = 'Das Passwort muss mindestens 10 Zeichen lang sein.';
    } elseif ($pass !== $pass2) {
        $errors[] = 'Die beiden Passwörter stimmen nicht überein.';
    }
    if (!isset(CONTROLLER[$v['controller']])) {
        $errors[] = 'Bitte wähle aus, womit du spielst.';
    }
    if (str_len($v['discord']) > 40) {
        $errors[] = 'Discord-Name ist zu lang.';
    }
    if (str_len($v['motivation']) > 1000) {
        $errors[] = 'Der Text "Warum willst du testen?" ist zu lang (max. 1000 Zeichen).';
    }
    if (empty($_POST['datenschutz'])) {
        $errors[] = 'Bitte stimme der Datenschutzerklärung zu.';
    }

    if (!$errors) {
        $dup = q('SELECT username, email FROM users WHERE LOWER(username) = LOWER(?) OR email = ?', [$v['username'], $v['email']])->fetch();
        if ($dup) {
            $errors[] = strtolower($dup['email']) === $v['email']
                ? 'Mit dieser E-Mail gibt es schon ein Konto. Bitte melde dich an.'
                : 'Dieser Fahrername ist schon vergeben.';
        }
    }

    if (!$errors) {
        note_attempt('register');
        $auto = auto_approve_active();   // Auto-Modus aus der Verwaltung: sofort bestätigt
        q('INSERT INTO users (username, email, password_hash, controller, discord, motivation, created_at, alpha_status, decided_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)', [
            $v['username'], $v['email'], password_hash($pass, PASSWORD_DEFAULT),
            $v['controller'], $v['discord'], $v['motivation'], now_utc(),
            $auto ? 'bestaetigt' : 'offen', $auto ? now_utc() : null,
        ]);
        login_user((int)db()->lastInsertId());
        flash('ok', $auto
            ? 'Willkommen bei Kurvenfieber! Du bist sofort für die Closed Alpha freigeschaltet.'
            : 'Willkommen bei Kurvenfieber! Deine Anmeldung für die Closed Alpha ist eingegangen.');
        redirect('/konto.php');
    }
}
$_SESSION['reg_form_at'] = time();

page_head('Registrieren');
?>
<section class="section form-page">
  <div class="card form-card">
    <h1>Für die Closed Alpha registrieren</h1>
    <?php if (auto_approve_active()): ?>
      <p><span class="badge badge-ok">Sofort dabei</span> Wer sich jetzt registriert, ist direkt für die Closed Alpha freigeschaltet.</p>
    <?php else: ?>
      <p class="muted">Mit deinem Konto bewirbst du dich gleichzeitig als Tester. Den Status siehst du danach jederzeit in deinem Konto.</p>
    <?php endif; ?>
    <?php if ($errors): ?>
      <div class="errors"><?php foreach ($errors as $er): ?><p><?= e($er) ?></p><?php endforeach; ?></div>
    <?php endif; ?>
    <form method="post" autocomplete="on" novalidate>
      <?= csrf_field() ?>
      <label>Fahrername <small>(wird im Spiel und auf der Seite angezeigt)</small>
        <input name="username" value="<?= e($v['username']) ?>" maxlength="20" required autocomplete="username">
      </label>
      <label>E-Mail
        <input type="email" name="email" value="<?= e($v['email']) ?>" maxlength="190" required autocomplete="email">
      </label>
      <div class="row2">
        <label>Passwort <small>(mind. 10 Zeichen)</small>
          <input type="password" name="password" minlength="10" required autocomplete="new-password">
        </label>
        <label>Passwort wiederholen
          <input type="password" name="password2" minlength="10" required autocomplete="new-password">
        </label>
      </div>
      <label>Womit spielst du?
        <select name="controller" required>
          <option value="">Bitte wählen</option>
          <?php foreach (CONTROLLER as $k => $t): ?>
            <option value="<?= e($k) ?>"<?= $v['controller'] === $k ? ' selected' : '' ?>><?= e($t) ?></option>
          <?php endforeach; ?>
        </select>
      </label>
      <label>Discord-Name <small>(freiwillig)</small>
        <input name="discord" value="<?= e($v['discord']) ?>" maxlength="40">
      </label>
      <label>Warum willst du testen? <small>(freiwillig)</small>
        <textarea name="motivation" rows="3" maxlength="1000"><?= e($v['motivation']) ?></textarea>
      </label>
      <div class="hp" aria-hidden="true"><label>Website <input name="website" tabindex="-1" autocomplete="off"></label></div>
      <label class="check"><input type="checkbox" name="datenschutz" value="1"> Ich habe die <a href="/datenschutz.php" target="_blank">Datenschutzerklärung</a> gelesen und bin einverstanden, dass meine Angaben für die Closed Alpha gespeichert werden.</label>
      <button class="btn btn-big full" type="submit">Konto erstellen & anmelden</button>
    </form>
    <p class="muted center">Schon registriert? <a href="/login.php">Hier anmelden</a></p>
  </div>
</section>
<?php page_foot();
