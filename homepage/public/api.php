<?php
declare(strict_types=1);
// Schnittstelle fürs Spiel: Anmelden, Profil holen/speichern, Profilbild hoch-/herunterladen.
//   POST api.php?a=login     {"login": Name oder E-Mail, "password"}        -> {"token", "profile"}
//   GET  api.php?a=profile   (Authorization: Bearer TOKEN)                   -> {"profile"}
//   POST api.php?a=profile   {name?, avatar?, banner?, banner_style?, banner_id?, title?, banners_owned?, titles_owned?, updated_at?}
//   POST api.php?a=avatar    Rohdaten des Bildes (PNG/JPG/WEBP), leer = Bild entfernen
//   GET  api.php?a=feedback  -> {"items": [...], "categories": {key: name}}
//   POST api.php?a=feedback  {category, title, body} -> {"ok"} oder {"errors"}
//   POST api.php?a=logout
require __DIR__ . '/../app/bootstrap.php';
require __DIR__ . '/../app/game_profile.php';

header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: no-store');

function out(int $code, array $data): never
{
    http_response_code($code);
    echo json_encode($data, JSON_UNESCAPED_UNICODE);
    exit;
}

$a = (string)($_GET['a'] ?? '');
$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';

if ($a === 'login' && $method === 'POST') {
    $in = json_decode((string)file_get_contents('php://input'), true) ?: [];
    if (too_many_attempts('api')) {
        out(429, ['error' => 'Zu viele Versuche. Bitte in 15 Minuten erneut probieren.']);
    }
    $login = trim((string)($in['login'] ?? ''));
    $u = q('SELECT * FROM users WHERE LOWER(username) = LOWER(?) OR LOWER(email) = LOWER(?)', [$login, $login])->fetch();
    if (!$u || !password_verify((string)($in['password'] ?? ''), $u['password_hash'])) {
        note_attempt('api');
        out(401, ['error' => 'Name/E-Mail oder Passwort stimmt nicht.']);
    }
    q('UPDATE users SET last_login = ? WHERE id = ?', [now_utc(), $u['id']]);
    out(200, ['token' => api_token_create((int)$u['id']), 'profile' => gp_json($u)]);
}

$u = api_user();
if (!$u) {
    out(401, ['error' => 'Nicht angemeldet.']);
}
$uid = (int)$u['id'];

if ($a === 'profile' && $method === 'GET') {
    out(200, ['profile' => gp_json($u)]);
}
if ($a === 'profile' && $method === 'POST') {
    $in = json_decode((string)file_get_contents('php://input'), true);
    if (!is_array($in)) {
        out(400, ['error' => 'Ungültige Daten.']);
    }
    $errs = [];
    if (isset($in['name']) && (string)$in['name'] !== $u['username']) {
        $e = gp_rename($uid, (string)$in['name']);
        if ($e) {
            $errs[] = $e;
        }
    }
    $errs = array_merge($errs, gp_save($uid, $in));
    $u = q('SELECT * FROM users WHERE id = ?', [$uid])->fetch();
    out(200, ['profile' => gp_json($u), 'errors' => $errs]);
}
if ($a === 'avatar' && $method === 'POST') {
    $bytes = (string)file_get_contents('php://input', false, null, 0, AVATAR_MAX_BYTES + 1);
    if ($bytes === '') {
        gp_remove_avatar($uid);
    } else {
        $e = gp_store_avatar($uid, $bytes);
        if ($e) {
            out(400, ['error' => $e]);
        }
    }
    out(200, ['profile' => gp_json($u)]);
}
if ($a === 'feedback' && $method === 'GET') {
    out(200, ['items' => fb_list_json($uid), 'categories' => FEEDBACK_KATEGORIEN]);
}
if ($a === 'feedback' && $method === 'POST') {
    $in = json_decode((string)file_get_contents('php://input'), true);
    if (!is_array($in)) {
        out(400, ['error' => 'Ungültige Daten.']);
    }
    $cat = (string)($in['category'] ?? '');
    $title = trim((string)($in['title'] ?? ''));
    $body = trim((string)($in['body'] ?? ''));
    $errs = fb_check($uid, $cat, $title, $body);
    if ($errs) {
        out(400, ['error' => $errs[0], 'errors' => $errs]);
    }
    q('INSERT INTO feedback (user_id, category, title, body, created_at) VALUES (?, ?, ?, ?, ?)', [$uid, $cat, $title, $body, now_utc()]);
    out(200, ['ok' => true, 'items' => fb_list_json($uid)]);
}
if ($a === 'logout' && $method === 'POST') {
    $h = $_SERVER['HTTP_AUTHORIZATION'] ?? '';
    if (preg_match('/^Bearer\s+([0-9a-f]{64})$/', $h, $m)) {
        q('DELETE FROM api_tokens WHERE token_hash = ?', [hash('sha256', $m[1])]);
    }
    out(200, ['ok' => true]);
}
out(404, ['error' => 'Unbekannt.']);
