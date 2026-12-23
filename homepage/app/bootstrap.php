<?php
declare(strict_types=1);

// Gemeinsamer Start für alle Seiten: Konfiguration, Datenbank, Sitzung, Helfer.

const KF_ROOT = __DIR__ . '/..';

$cfgFile = getenv('KF_CONFIG') ?: KF_ROOT . '/config.php';
if (!is_file($cfgFile)) {
    http_response_code(500);
    exit('config.php fehlt. Bitte config.example.php kopieren und anpassen.');
}
$GLOBALS['KF_CFG'] = require $cfgFile;
date_default_timezone_set('UTC');

function cfg(string $key, $default = null)
{
    return $GLOBALS['KF_CFG'][$key] ?? $default;
}

function db(): PDO
{
    static $pdo = null;
    if ($pdo === null) {
        $pdo = new PDO(cfg('db_dsn'), cfg('db_user'), cfg('db_pass'), [
            PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            PDO::ATTR_EMULATE_PREPARES => false,
        ]);
        if ($pdo->getAttribute(PDO::ATTR_DRIVER_NAME) === 'sqlite') {
            $pdo->exec('PRAGMA foreign_keys = ON');
        }
    }
    return $pdo;
}

function q(string $sql, array $params = []): PDOStatement
{
    $st = db()->prepare($sql);
    $st->execute($params);
    return $st;
}

function now_utc(): string
{
    return gmdate('Y-m-d H:i:s');
}

// Startzeitpunkt als Unix-Zeit (aus deutscher Zeit umgerechnet).
function release_ts(): int
{
    $dt = new DateTimeImmutable(cfg('release_at'), new DateTimeZone(cfg('timezone', 'Europe/Berlin')));
    return $dt->getTimestamp();
}

function is_released(): bool
{
    return time() >= release_ts();
}

// Darf dieses Konto das Spiel laden (Setup + Launcher-Updates)?
// Admin immer; bestätigte Tester ab Startzeit; mit "Vorab-Zugang" (Freunde) sofort.
function can_download(array $u): bool
{
    if ($u['role'] === 'admin') {
        return true;
    }
    if ($u['alpha_status'] !== 'bestaetigt') {
        return false;
    }
    return is_released() || !empty($u['early_access']);
}

// Download zählen. Den Zeitpunkt nur beim wirklich ersten Mal merken: Wer schon vor dem 23.12.2026 geladen
// hatte, bekommt kein falsches Datum. first_download steht vorn, weil MariaDB SET von links nach rechts auswertet.
function note_download(int $uid): void
{
    q('UPDATE users SET first_download = CASE WHEN downloads = 0 THEN ? ELSE first_download END, downloads = downloads + 1 WHERE id = ?', [now_utc(), $uid]);
}

// Ordner mit Kurvenfieber_Setup.exe, manifest.json und files/ (schreibt server/client/client_build.sh)
function updates_dir(): string
{
    $d = (string)cfg('updates_dir', '');
    if ($d === '') {
        $d = dirname((string)cfg('download_file'));
    }
    return rtrim($d, '/');
}

// Datei aus dem Update-Ordner ausliefern (Nginx X-Accel, sonst PHP)
function send_update_file(string $rel, string $downloadName = ''): never
{
    $path = updates_dir() . '/' . $rel;
    header_remove('Content-Type');
    header('Content-Type: application/octet-stream');
    header('Cache-Control: private, no-store');
    if ($downloadName !== '') {
        header('Content-Disposition: attachment; filename="' . str_replace('"', '', $downloadName) . '"');
    }
    if (cfg('download_x_accel', false)) {
        // Nginx liefert aus dem internen Ort /_spieldatei/ (= storage/downloads/) aus.
        header('X-Accel-Redirect: /_spieldatei/' . implode('/', array_map('rawurlencode', explode('/', $rel))));
        exit;
    }
    header('Content-Length: ' . filesize($path));
    while (ob_get_level()) {
        ob_end_clean();
    }
    readfile($path);
    exit;
}

// UTC-Zeit aus der Datenbank in deutsche Zeit für die Anzeige.
function de_time(?string $utc): string
{
    if (!$utc) {
        return '';
    }
    $dt = new DateTimeImmutable($utc, new DateTimeZone('UTC'));
    return $dt->setTimezone(new DateTimeZone(cfg('timezone', 'Europe/Berlin')))->format('d.m.Y, H:i') . ' Uhr';
}

function e(?string $s): string
{
    return htmlspecialchars((string)$s, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
}

function client_ip(): string
{
    return $_SERVER['REMOTE_ADDR'] ?? '0.0.0.0';
}

// ---------- Sitzung ----------

function start_session(): void
{
    if (session_status() === PHP_SESSION_ACTIVE) {
        return;
    }
    session_name('kf_sess');
    session_set_cookie_params([
        'lifetime' => 0,
        'path' => '/',
        'secure' => (bool)cfg('secure_cookies', true),
        'httponly' => true,
        'samesite' => 'Lax',
    ]);
    ini_set('session.use_strict_mode', '1');
    ini_set('session.use_only_cookies', '1');
    session_start();
    // Nach 30 Tagen Inaktivität abmelden.
    if (isset($_SESSION['seen']) && time() - $_SESSION['seen'] > 30 * 86400) {
        $_SESSION = [];
        session_regenerate_id(true);
    }
    $_SESSION['seen'] = time();
}

function send_security_headers(): void
{
    header('X-Content-Type-Options: nosniff');
    header('X-Frame-Options: DENY');
    header('Referrer-Policy: strict-origin-when-cross-origin');
    header("Content-Security-Policy: default-src 'self'; img-src 'self' data:; style-src 'self'; script-src 'self'; font-src 'self'; frame-ancestors 'none'; form-action 'self'; base-uri 'self'");
    header('Permissions-Policy: camera=(), microphone=(), geolocation=()');
}

start_session();
send_security_headers();

// ---------- CSRF ----------

function csrf_token(): string
{
    if (empty($_SESSION['csrf'])) {
        $_SESSION['csrf'] = bin2hex(random_bytes(32));
    }
    return $_SESSION['csrf'];
}

function csrf_field(): string
{
    return '<input type="hidden" name="csrf" value="' . e(csrf_token()) . '">';
}

function require_post_csrf(): void
{
    if ($_SERVER['REQUEST_METHOD'] !== 'POST' || !hash_equals(csrf_token(), (string)($_POST['csrf'] ?? ''))) {
        http_response_code(400);
        exit('Ungültige Anfrage. Bitte Seite neu laden und erneut versuchen.');
    }
}

// ---------- Hinweise (Flash) ----------

function flash(string $type, string $msg): void
{
    $_SESSION['flash'][] = [$type, $msg];
}

function take_flashes(): array
{
    $f = $_SESSION['flash'] ?? [];
    unset($_SESSION['flash']);
    return $f;
}

function redirect(string $path): never
{
    header('Location: ' . $path, true, 303);
    exit;
}

// ---------- Anmeldung ----------

function current_user(): ?array
{
    static $user = false;
    if ($user === false) {
        $user = null;
        if (!empty($_SESSION['uid'])) {
            $user = q('SELECT * FROM users WHERE id = ?', [$_SESSION['uid']])->fetch() ?: null;
            if (!$user) {
                unset($_SESSION['uid']);
            }
        }
    }
    return $user;
}

function require_login(): array
{
    $u = current_user();
    if (!$u) {
        $_SESSION['after_login'] = parse_url($_SERVER['REQUEST_URI'] ?? '/konto.php', PHP_URL_PATH);
        flash('info', 'Bitte melde dich zuerst an.');
        redirect('/login.php');
    }
    return $u;
}

function require_admin(): array
{
    $u = require_login();
    if ($u['role'] !== 'admin') {
        http_response_code(403);
        exit('Kein Zugriff.');
    }
    return $u;
}

function login_user(int $id): void
{
    session_regenerate_id(true);
    $_SESSION['uid'] = $id;
    unset($_SESSION['csrf']);
    q('UPDATE users SET last_login = ? WHERE id = ?', [now_utc(), $id]);
}

// Schutz gegen Passwort-Raten: max. 8 Fehlversuche je IP in 15 Minuten.
function too_many_attempts(string $kind, int $max = 8, int $minutes = 15): bool
{
    $since = gmdate('Y-m-d H:i:s', time() - $minutes * 60);
    $n = (int)q('SELECT COUNT(*) FROM attempts WHERE ip = ? AND kind = ? AND created_at > ?', [client_ip(), $kind, $since])->fetchColumn();
    return $n >= $max;
}

function note_attempt(string $kind): void
{
    q('INSERT INTO attempts (ip, kind, created_at) VALUES (?, ?, ?)', [client_ip(), $kind, now_utc()]);
    // Alte Einträge aufräumen.
    if (random_int(1, 50) === 1) {
        q('DELETE FROM attempts WHERE created_at < ?', [gmdate('Y-m-d H:i:s', time() - 86400)]);
    }
}

// ---------- Texte ----------

const ALPHA_STATUS = [
    'offen' => ['In Prüfung', 'warte'],
    'bestaetigt' => ['Bestätigt', 'ok'],
    'abgelehnt' => ['Abgelehnt', 'nein'],
];

const FEEDBACK_STATUS = [
    'offen' => ['Wird geprüft', 'warte'],
    'belohnt' => ['Freigegeben, Belohnung', 'ok'],
    'abgelehnt' => ['Nicht freigegeben', 'nein'],
];

// Belohnungen für Feedback (im Spiel unter Feedback abholbar): Art => [Name, Menge nötig, max. Menge]
const REWARD_KINDS = [
    'cr' => ['Credits', true, 100000],
    'box' => ['Loot-Boxen', true, 20],
    'xp' => ['XP', true, 100000],
    'lvl' => ['Level-Up', true, 10],
    'banner' => ['Banner', false, 1],
    'title' => ['Titel', false, 1],
    'skin' => ['Skin', false, 1],
];

const FEEDBACK_KATEGORIEN = [
    'bug' => 'Fehler / Bug',
    'strecke' => 'Strecke',
    'steuerung' => 'Steuerung & Fahrgefühl',
    'grafik' => 'Grafik & Sound',
    'online' => 'Online & Verbindung',
    'idee' => 'Idee / Wunsch',
    'sonstiges' => 'Sonstiges',
];

const CONTROLLER = [
    'ps' => 'PlayStation-Controller',
    'xbox' => 'Xbox-Controller',
    'andere' => 'Anderer Controller',
    'tastatur' => 'Tastatur',
];

function badge(array $map, string $key): string
{
    [$text, $cls] = $map[$key] ?? [$key, 'warte'];
    return '<span class="badge badge-' . e($cls) . '">' . e($text) . '</span>';
}

function str_len(string $s): int
{
    return mb_strlen($s, 'UTF-8');
}
