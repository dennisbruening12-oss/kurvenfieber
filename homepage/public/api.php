<?php
declare(strict_types=1);
// Schnittstelle fürs Spiel: Anmelden, Profil holen/speichern, Profilbild hoch-/herunterladen.
//   POST api.php?a=login     {"login": Name oder E-Mail, "password"}        -> {"token", "profile"}
//   GET  api.php?a=profile   (Authorization: Bearer TOKEN)                   -> {"profile"}
//   POST api.php?a=profile   {name?, avatar?, banner?, banner_style?, banner_id?, title?, banners_owned?, titles_owned?, updated_at?}
//   POST api.php?a=avatar    Rohdaten des Bildes (PNG/JPG/WEBP), leer = Bild entfernen
//   GET  api.php?a=feedback  -> {"items": [...], "categories": {key: name}}
//   POST api.php?a=feedback  {category, title, body} -> {"ok"} oder {"errors"}
//   POST api.php?a=feedback_claim {id}  -> {"reward": {id, kind, amount, item, veh, text}, "items"} oder {"error"}
//   POST api.php?a=presence  {state}            -> {"party", "invites", "fb_rewards"} (alle paar Sekunden)
//   POST api.php?a=party     {do: invite|accept|decline|leave, name?, id?} -> {"party", "invites"} oder {"error"}
//   POST api.php?a=matchmake {mode, exclude: [ports], wait} -> {"port"} oder {"wait": true} (Party-Leiter: alle folgen)
//   POST api.php?a=friends   {do: create|join|invite|accept|decline, code?, name?, id?}
//        create -> {"port", "code"}, join -> {"port", "code"}, invite -> {"ok"}, accept -> {"port", "code"}
//   GET  api.php?a=buddies   -> {"list": [{name, state: menu|race|offline}], "requests": [{id, from}], "sent": [{id, to}], "avoid": [names]}
//   POST api.php?a=buddies   {do: request|accept|decline|withdraw|remove|avoid|unavoid, name?, id?} -> {"msg", "friends"} oder {"error"}
//        (Freundesliste, Dennis 20.12.; steckt auch in presence unter "friends")
//   GET/POST api.php?a=stats  {stats}            -> Statistiken speichern/holen
//   POST api.php?a=logout
//   GET  api.php?a=update    (ohne Anmeldung) -> manifest.json des Launchers {version, exe, notes, launcher, files: [{p, h, s}], total}
//   GET  api.php?a=file&h=SHA256 | &f=launcher  -> Spieldatei / neue Launcher-exe (nur wer laden darf, sonst 403 mit release_ts)
require __DIR__ . '/../app/bootstrap.php';
require __DIR__ . '/../app/game_profile.php';
require __DIR__ . '/../app/social.php';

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

if ($a === 'update') {
    $m = @file_get_contents(updates_dir() . '/manifest.json');
    if ($m === false) {
        out(503, ['error' => 'Noch keine Spielversion veröffentlicht.']);
    }
    header('Content-Length: ' . strlen($m));
    echo $m;
    exit;
}

$u = api_user();
if (!$u) {
    out(401, ['error' => 'Nicht angemeldet.']);
}

if ($a === 'file') {
    if (!can_download($u)) {
        $msg = $u['alpha_status'] === 'bestaetigt'
            ? 'Die Closed Alpha startet am 23.12.2026 um 17:00 Uhr.'
            : 'Das Spiel ist nur für bestätigte Tester der Closed Alpha.';
        out(403, ['error' => $msg, 'release_ts' => $u['alpha_status'] === 'bestaetigt' ? release_ts() : 0]);
    }
    if (($_GET['f'] ?? '') === 'launcher') {
        $rel = 'Kurvenfieber_Setup.exe';
    } else {
        $h = strtolower((string)($_GET['h'] ?? ''));
        if (!preg_match('/^[0-9a-f]{64}$/', $h)) {
            out(400, ['error' => 'Ungültige Datei.']);
        }
        $rel = 'files/' . substr($h, 0, 2) . '/' . $h;
    }
    if (!is_file(updates_dir() . '/' . $rel)) {
        out(404, ['error' => 'Datei nicht gefunden. Bitte Launcher neu starten.']);
    }
    send_update_file($rel);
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
if ($a === 'feedback_claim' && $method === 'POST') {
    $in = json_decode((string)file_get_contents('php://input'), true) ?: [];
    $r = fb_claim($uid, (int)($in['id'] ?? 0));
    if (is_string($r)) {
        out(400, ['error' => $r, 'items' => fb_list_json($uid)]);
    }
    out(200, ['reward' => $r, 'items' => fb_list_json($uid)]);
}
if ($a === 'presence' && $method === 'POST') {
    $in = json_decode((string)file_get_contents('php://input'), true) ?: [];
    presence_touch($uid, (string)($in['state'] ?? 'menu'));
    out(200, social_json($uid) + ['fb_rewards' => fb_open_rewards($uid)]);
}
if ($a === 'party' && $method === 'POST') {
    $in = json_decode((string)file_get_contents('php://input'), true) ?: [];
    $do = (string)($in['do'] ?? '');
    $err = null;
    if ($do === 'invite') {
        $err = party_invite($uid, (string)($in['name'] ?? ''));
    } elseif ($do === 'accept' || $do === 'decline') {
        $err = party_answer($uid, (int)($in['id'] ?? 0), $do === 'accept');
    } elseif ($do === 'leave') {
        party_leave($uid);
    } else {
        $err = 'Unbekannt.';
    }
    if ($err) {
        out(400, ['error' => $err]);
    }
    out(200, social_json($uid));
}
if ($a === 'matchmake' && $method === 'POST') {
    $in = json_decode((string)file_get_contents('php://input'), true) ?: [];
    $mode = (string)($in['mode'] ?? '');
    if (!in_array($mode, ['einzel', 'gesamt', 'chaos', 'cup'], true)) {
        out(400, ['error' => 'Unbekannter Modus.']);
    }
    $p = party_of($uid);
    $size = 1;
    if ($p) {
        if ((int)$p['leader_id'] !== $uid) {
            out(400, ['error' => 'Nur der Party-Leiter sucht ein Rennen.']);
        }
        foreach (party_members((int)$p['id']) as $m) {
            if ((int)$m['id'] !== $uid && is_online((int)$m['id'])) {
                $size++;
            }
        }
    }
    $ex = array_values(array_filter(array_map('intval', (array)($in['exclude'] ?? []))));
    $wait = !empty($in['wait']);
    $port = matchmake($mode, $size, $ex, $wait, $uid);
    if ($port === 0) {
        out(200, ['wait' => true]);   // noch kein Raum mit Mitspielern: das Spiel fragt gleich nochmal
    }
    if ($port === null) {
        out(503, ['error' => 'Gerade sind alle Räume belegt. Bitte gleich nochmal versuchen.']);
    }
    if ($p) {
        q('UPDATE parties SET go_port = ?, go_mode = ?, go_ts = ? WHERE id = ?', [$port, $mode, time(), $p['id']]);
    }
    out(200, ['port' => $port]);
}
if ($a === 'friends' && $method === 'POST') {
    $in = json_decode((string)file_get_contents('php://input'), true) ?: [];
    $do = (string)($in['do'] ?? '');
    if ($do === 'create') {
        $r = friend_room_create($uid);
        if ($r === null) {
            out(503, ['error' => 'Gerade sind alle Freundesräume belegt. Bitte gleich nochmal versuchen.']);
        }
        out(200, ['port' => $r[0], 'code' => $r[1]]);
    }
    if ($do === 'join') {
        $code = friend_code_clean((string)($in['code'] ?? ''));
        $port = friend_room_port($code);
        if ($port === null) {
            out(404, ['error' => 'Zu diesem Raumcode gibt es keinen offenen Raum (oder er ist voll).']);
        }
        out(200, ['port' => $port, 'code' => $code]);
    }
    if ($do === 'invite') {
        $err = room_invite($uid, (string)($in['name'] ?? ''), (string)($in['code'] ?? ''));
        if ($err) {
            out(400, ['error' => $err]);
        }
        out(200, ['ok' => true]);
    }
    if ($do === 'accept' || $do === 'decline') {
        $r = room_invite_answer($uid, (int)($in['id'] ?? 0), $do === 'accept');
        if (isset($r['error'])) {
            out(400, $r);
        }
        out(200, $r ?: ['ok' => true]);
    }
    out(400, ['error' => 'Unbekannt.']);
}
if ($a === 'buddies') {
    if ($method === 'POST') {
        $in = json_decode((string)file_get_contents('php://input'), true) ?: [];
        [$err, $msg] = friends_action($uid, (string)($in['do'] ?? ''), $in);
        if ($err) {
            out(400, ['error' => $err]);
        }
        out(200, ['msg' => $msg, 'friends' => friends_json($uid)]);
    }
    out(200, friends_json($uid));
}
if ($a === 'stats') {
    if ($method === 'POST') {
        $in = json_decode((string)file_get_contents('php://input'), true) ?: [];
        $data = json_encode($in['stats'] ?? [], JSON_UNESCAPED_UNICODE);
        if (strlen((string)$data) > 60000) {
            out(400, ['error' => 'Zu groß.']);
        }
        if (q('SELECT 1 FROM game_stats WHERE user_id = ?', [$uid])->fetch()) {
            q('UPDATE game_stats SET data = ?, updated_at = ? WHERE user_id = ?', [$data, now_utc(), $uid]);
        } else {
            q('INSERT INTO game_stats (user_id, data, updated_at) VALUES (?, ?, ?)', [$uid, $data, now_utc()]);
        }
        out(200, ['ok' => true]);
    }
    $r = q('SELECT data FROM game_stats WHERE user_id = ?', [$uid])->fetch();
    out(200, ['stats' => $r ? json_decode((string)$r['data'], true) : new stdClass()]);
}
if ($a === 'logout' && $method === 'POST') {
    $h = $_SERVER['HTTP_AUTHORIZATION'] ?? '';
    if (preg_match('/^Bearer\s+([0-9a-f]{64})$/', $h, $m)) {
        q('DELETE FROM api_tokens WHERE token_hash = ?', [hash('sha256', $m[1])]);
    }
    out(200, ['ok' => true]);
}
out(404, ['error' => 'Unbekannt.']);
