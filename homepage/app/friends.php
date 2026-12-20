<?php
declare(strict_types=1);

// Freundesystem (Dennis 20.12.): Freundesliste, Freundschaftsanfragen per Fahrername (Spiel, Lobby,
// Homepage) und "Spieler meiden" fürs Matchmaking. Spiel und Homepage nutzen dieselben Tabellen,
// daher gilt jede Änderung sofort auf beiden Seiten.
// - friendships: je Freundschaft zwei Zeilen (A->B und B->A), so reicht eine einfache Abfrage.
// - friend_requests: offene Anfragen. Fragt B bei A an, während A bei B schon angefragt hat,
//   werden beide sofort Freunde.
// - avoids: wen ich meide. Das Matchmaking (social.php) legt Spieler, von denen einer den anderen
//   meidet, möglichst nicht in denselben Casual-Raum.
// Braucht social.php (ONLINE_SECS).

const FRIENDS_MAX = 100;
const FRIEND_REQ_OPEN_MAX = 50;

function user_by_name(string $name): ?array
{
    $r = q('SELECT id, username FROM users WHERE LOWER(username) = LOWER(?)', [trim($name)])->fetch();
    return $r ?: null;
}

function are_friends(int $a, int $b): bool
{
    return (bool)q('SELECT 1 FROM friendships WHERE user_id = ? AND friend_id = ?', [$a, $b])->fetch();
}

function friend_count(int $uid): int
{
    return (int)q('SELECT COUNT(*) FROM friendships WHERE user_id = ?', [$uid])->fetchColumn();
}

function friendship_make(int $a, int $b): void
{
    q('DELETE FROM friend_requests WHERE (from_id = ? AND to_id = ?) OR (from_id = ? AND to_id = ?)', [$a, $b, $b, $a]);
    if (!are_friends($a, $b)) {
        q('INSERT INTO friendships (user_id, friend_id, created_at) VALUES (?, ?, ?)', [$a, $b, now_utc()]);
        q('INSERT INTO friendships (user_id, friend_id, created_at) VALUES (?, ?, ?)', [$b, $a, now_utc()]);
    }
}

// Anfrage per Fahrername. Rückgabe: [Fehlertext|null, Meldung]
function friend_request(int $uid, string $name): array
{
    $to = user_by_name($name);
    if (!$to) {
        return ['Keinen Fahrer mit diesem Namen gefunden.', ''];
    }
    $tid = (int)$to['id'];
    if ($tid === $uid) {
        return ['Dich selbst kannst du nicht als Freund hinzufügen.', ''];
    }
    if (are_friends($uid, $tid)) {
        return [$to['username'] . ' ist schon dein Freund.', ''];
    }
    if (friend_count($uid) >= FRIENDS_MAX) {
        return ['Deine Freundesliste ist voll (höchstens ' . FRIENDS_MAX . ').', ''];
    }
    // Hat der andere schon bei mir angefragt? Dann gleich Freunde.
    if (q('SELECT 1 FROM friend_requests WHERE from_id = ? AND to_id = ?', [$tid, $uid])->fetch()) {
        if (friend_count($tid) >= FRIENDS_MAX) {
            return ['Die Freundesliste von ' . $to['username'] . ' ist voll.', ''];
        }
        friendship_make($uid, $tid);
        return [null, 'Du und ' . $to['username'] . ' seid jetzt Freunde.'];
    }
    if (q('SELECT 1 FROM friend_requests WHERE from_id = ? AND to_id = ?', [$uid, $tid])->fetch()) {
        return [null, 'Deine Anfrage an ' . $to['username'] . ' ist schon unterwegs.'];
    }
    $open = (int)q('SELECT COUNT(*) FROM friend_requests WHERE from_id = ?', [$uid])->fetchColumn();
    if ($open >= FRIEND_REQ_OPEN_MAX) {
        return ['Du hast schon sehr viele offene Anfragen. Warte, bis welche beantwortet sind.', ''];
    }
    q('INSERT INTO friend_requests (from_id, to_id, created_at) VALUES (?, ?, ?)', [$uid, $tid, now_utc()]);
    return [null, 'Freundschaftsanfrage an ' . $to['username'] . ' geschickt.'];
}

// Anfrage annehmen/ablehnen (an mich) oder zurückziehen (von mir). Rückgabe: [Fehler|null, Meldung]
function friend_answer(int $uid, int $id, string $do): array
{
    if ($do === 'withdraw') {
        q('DELETE FROM friend_requests WHERE id = ? AND from_id = ?', [$id, $uid]);
        return [null, 'Anfrage zurückgezogen.'];
    }
    $r = q('SELECT r.from_id, u.username FROM friend_requests r JOIN users u ON u.id = r.from_id WHERE r.id = ? AND r.to_id = ?', [$id, $uid])->fetch();
    if (!$r) {
        return ['Die Anfrage gibt es nicht mehr.', ''];
    }
    if ($do !== 'accept') {
        q('DELETE FROM friend_requests WHERE id = ?', [$id]);
        return [null, 'Anfrage von ' . $r['username'] . ' abgelehnt.'];
    }
    if (friend_count($uid) >= FRIENDS_MAX) {
        return ['Deine Freundesliste ist voll (höchstens ' . FRIENDS_MAX . ').', ''];
    }
    friendship_make($uid, (int)$r['from_id']);
    return [null, 'Du und ' . $r['username'] . ' seid jetzt Freunde.'];
}

function friend_remove(int $uid, string $name): array
{
    $o = user_by_name($name);
    if (!$o) {
        return ['Keinen Fahrer mit diesem Namen gefunden.', ''];
    }
    q('DELETE FROM friendships WHERE (user_id = ? AND friend_id = ?) OR (user_id = ? AND friend_id = ?)', [$uid, $o['id'], $o['id'], $uid]);
    return [null, $o['username'] . ' ist nicht mehr in deiner Freundesliste.'];
}

function avoid_set(int $uid, string $name, bool $on): array
{
    $o = user_by_name($name);
    if (!$o) {
        return ['Keinen Fahrer mit diesem Namen gefunden.', ''];
    }
    if ((int)$o['id'] === $uid) {
        return ['Dich selbst kannst du nicht meiden.', ''];
    }
    q('DELETE FROM avoids WHERE user_id = ? AND avoid_id = ?', [$uid, $o['id']]);
    if (!$on) {
        return [null, 'Du meidest ' . $o['username'] . ' nicht mehr.'];
    }
    q('INSERT INTO avoids (user_id, avoid_id, created_at) VALUES (?, ?, ?)', [$uid, $o['id'], now_utc()]);
    return [null, 'Du landest mit ' . $o['username'] . ' möglichst nicht mehr im selben Casual-Raum.'];
}

// Nutzer, mit denen $uid nicht zusammen in einen Raum soll (meidet oder wird gemieden):
// [user_id => Fahrername klein]
function avoid_pairs(int $uid): array
{
    $out = [];
    $rows = q('SELECT u.id, u.username FROM avoids a JOIN users u ON u.id = a.avoid_id WHERE a.user_id = ?
               UNION SELECT u.id, u.username FROM avoids a JOIN users u ON u.id = a.user_id WHERE a.avoid_id = ?', [$uid, $uid])->fetchAll();
    foreach ($rows as $r) {
        $out[(int)$r['id']] = mb_strtolower((string)$r['username']);
    }
    return $out;
}

// Alles für Spiel und Homepage: Freunde (online zuerst), Anfragen an mich, eigene Anfragen, Gemiedene
function friends_json(int $uid): array
{
    $list = [];
    $rows = q('SELECT u.username, p.last_seen, p.state FROM friendships f JOIN users u ON u.id = f.friend_id
               LEFT JOIN presence p ON p.user_id = u.id WHERE f.user_id = ?', [$uid])->fetchAll();
    foreach ($rows as $r) {
        $st = 'offline';
        if ($r['last_seen'] !== null && strtotime($r['last_seen'] . ' UTC') > time() - ONLINE_SECS) {
            $st = $r['state'] === 'race' ? 'race' : 'menu';
        }
        // "zuletzt online" nur für Offline-Freunde, sonst ändert sich die Liste bei jeder Anwesenheitsmeldung
        $list[] = ['name' => $r['username'], 'state' => $st, 'seen' => $st === 'offline' ? (string)($r['last_seen'] ?? '') : ''];
    }
    $rank = ['menu' => 0, 'race' => 1, 'offline' => 2];
    usort($list, fn($a, $b) => [$rank[$a['state']], mb_strtolower($a['name'])] <=> [$rank[$b['state']], mb_strtolower($b['name'])]);
    $in = [];
    foreach (q('SELECT r.id, u.username FROM friend_requests r JOIN users u ON u.id = r.from_id WHERE r.to_id = ? ORDER BY r.id', [$uid])->fetchAll() as $r) {
        $in[] = ['id' => (int)$r['id'], 'from' => $r['username']];
    }
    $sent = [];
    foreach (q('SELECT r.id, u.username FROM friend_requests r JOIN users u ON u.id = r.to_id WHERE r.from_id = ? ORDER BY r.id', [$uid])->fetchAll() as $r) {
        $sent[] = ['id' => (int)$r['id'], 'to' => $r['username']];
    }
    $av = [];
    foreach (q('SELECT u.username FROM avoids a JOIN users u ON u.id = a.avoid_id WHERE a.user_id = ? ORDER BY u.username', [$uid])->fetchAll() as $r) {
        $av[] = $r['username'];
    }
    return ['list' => $list, 'requests' => $in, 'sent' => $sent, 'avoid' => $av];
}

// Konto gelöscht: alle Einträge entfernen (SQLite beachtet ON DELETE CASCADE nur mit foreign_keys=ON)
function friends_delete_user(int $uid): void
{
    q('DELETE FROM friendships WHERE user_id = ? OR friend_id = ?', [$uid, $uid]);
    q('DELETE FROM friend_requests WHERE from_id = ? OR to_id = ?', [$uid, $uid]);
    q('DELETE FROM avoids WHERE user_id = ? OR avoid_id = ?', [$uid, $uid]);
}

// Eine Aktion aus Spiel oder Homepage. Rückgabe: [Fehler|null, Meldung]
function friends_action(int $uid, string $do, array $in): array
{
    $name = (string)($in['name'] ?? '');
    $id = (int)($in['id'] ?? 0);
    return match ($do) {
        'request' => friend_request($uid, $name),
        'accept', 'decline', 'withdraw' => friend_answer($uid, $id, $do),
        'remove' => friend_remove($uid, $name),
        'avoid' => avoid_set($uid, $name, true),
        'unavoid' => avoid_set($uid, $name, false),
        default => ['Unbekannt.', ''],
    };
}
