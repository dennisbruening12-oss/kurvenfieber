<?php
declare(strict_types=1);
require __DIR__ . '/../app/bootstrap.php';
require __DIR__ . '/../app/layout.php';

if (current_user()) {
    redirect('/konto.php');
}

$error = '';
$login = '';
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    require_post_csrf();
    $login = trim((string)($_POST['login'] ?? ''));
    $pass = (string)($_POST['password'] ?? '');
    if (too_many_attempts('login')) {
        $error = 'Zu viele Fehlversuche. Bitte warte 15 Minuten.';
    } else {
        $u = q('SELECT id, password_hash FROM users WHERE email = ? OR LOWER(username) = LOWER(?)', [strtolower($login), $login])->fetch();
        // Auch ohne Konto ein Hash prüfen, damit die Antwortzeit gleich bleibt.
        $ok = password_verify($pass, $u['password_hash'] ?? '$2y$10$R/gIuDlQyUTGf0n.wHBnGO62s6CwFAbpJxVMVuwDqZXKvff1.D8w2');
        if ($u && $ok) {
            if (password_needs_rehash($u['password_hash'], PASSWORD_DEFAULT)) {
                q('UPDATE users SET password_hash = ? WHERE id = ?', [password_hash($pass, PASSWORD_DEFAULT), $u['id']]);
            }
            login_user((int)$u['id']);
            $back = (string)($_SESSION['after_login'] ?? '/konto.php');
            unset($_SESSION['after_login']);
            redirect(preg_match('#^/[a-z_]+\.php(\#[a-z]+)?$#', $back) ? $back : '/konto.php');
        }
        note_attempt('login');
        $error = 'E-Mail/Fahrername oder Passwort stimmt nicht.';
    }
}

page_head('Anmelden');
?>
<section class="section form-page">
  <div class="card form-card small-card">
    <h1>Anmelden</h1>
    <?php if ($error): ?><div class="errors"><p><?= e($error) ?></p></div><?php endif; ?>
    <form method="post">
      <?= csrf_field() ?>
      <label>E-Mail oder Fahrername
        <input name="login" value="<?= e($login) ?>" required autocomplete="username">
      </label>
      <label>Passwort
        <input type="password" name="password" required autocomplete="current-password">
      </label>
      <button class="btn btn-big full" type="submit">Anmelden</button>
    </form>
    <p class="muted center">Noch kein Konto? <a href="/registrieren.php">Jetzt registrieren</a></p>
    <p class="muted center small">Passwort vergessen? Schreib uns über die Adresse im <a href="/impressum.php">Impressum</a>, wir setzen es zurück.</p>
  </div>
</section>
<?php page_foot();
