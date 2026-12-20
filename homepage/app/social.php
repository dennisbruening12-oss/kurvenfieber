<?php
declare(strict_types=1);

// Party, Anwesenheit und Matchmaking fürs Spiel (Closed Alpha, Dennis 19.12.).
// - Anwesenheit: Das Spiel meldet sich alle paar Sekunden (presence). Wer seit 30 s nichts
//   gemeldet hat, gilt als offline.
// - Party: bis zu 4 Fahrer. Einladung per Fahrername, Annehmen im Spiel. Der Party-Leiter sucht
//   einen Raum, die anderen folgen automatisch (go_port/go_ts).
// - Matchmaking: Die Raum-Server (Godot, je ein Prozess pro UDP-Port) schreiben ihren Zustand als
//   JSON in ROOMS_DIR. Hier wird ein passender Casual-Raum gewählt und kurz reserviert.

const PARTY_MAX = 4;
const ONLINE_SECS = 30;
const ROOM_STALE_SECS = 15;
const RESERVE_SECS = 25;
const MM_SEARCH_STALE = 8;   // so lange gilt eine Suche ohne neue Abfrage noch als aktiv

require_once __DIR__ . '/friends.php';

function rooms_dir(): string
{
    return (string)cfg('rooms_dir', '/var/lib/kurvenfieber/rooms');
}

function presence_touch(int $uid, string $state): void
{
    $state = substr(preg_replace('/[^a-z_]/', '', $state) ?? '', 0, 16);
    if (q('SELECT 1 FROM presence WHERE user_id = ?', [$uid])->fetch()) {
        q('UPDATE presence SET last_seen = ?, state = ? WHERE user_id = ?', [now_utc(), $state, $uid]);
    } else {
        q('INSERT INTO presence (user_id, last_seen, state) VALUES (?, ?, ?)', [$uid, now_utc(), $state]);
    }
}

function is_online(int $uid): bool
{
    $r = q('SELECT last_seen FROM presence WHERE user_id = ?', [$uid])->fetch();
    return $r && strtotime($r['last_seen'] . ' UTC') > time() - ONLINE_SECS;
}

function party_of(int $uid): ?array
{
    $r = q('SELECT p.* FROM party_members m JOIN parties p ON p.id = m.party_id WHERE m.user_id = ?', [$uid])->fetch();
    return $r ?: null;
}

function party_members(int $pid): array
{
    return q('SELECT u.id, u.username FROM party_members m JOIN users u ON u.id = m.user_id WHERE m.party_id = ? ORDER BY m.joined_at', [$pid])->fetchAll();
}

function party_leave(int $uid): void
{
    $p = party_of($uid);
    if (!$p) {
        return;
    }
    q('DELETE FROM party_members WHERE user_id = ?', [$uid]);
    $rest = party_members((int)$p['id']);
    if (count($rest) <= 1) {
        q('DELETE FROM party_members WHERE party_id = ?', [$p['id']]);
        q('DELETE FROM party_invites WHERE party_id = ?', [$p['id']]);
        q('DELETE FROM parties WHERE id = ?', [$p['id']]);
    } elseif ((int)$p['leader_id'] === $uid) {
        q('UPDATE parties SET leader_id = ? WHERE id = ?', [$rest[0]['id'], $p['id']]);
    }
}

// Einladen per Fahrername; legt bei Bedarf eine Party an. Gibt Fehlertext oder null zurück.
function party_invite(int $uid, string $name): ?string
{
    $to = q('SELECT id, username FROM users WHERE LOWER(username) = LOWER(?)', [trim($name)])->fetch();
    if (!$to) {
        return 'Keinen Fahrer mit diesem Namen gefunden.';
    }
    if ((int)$to['id'] === $uid) {
        return 'Dich selbst musst du nicht einladen.';
    }
    if (!is_online((int)$to['id'])) {
        return $to['username'] . ' ist gerade nicht im Spiel.';
    }
    $p = party_of($uid);
    if (!$p) {
        q('INSERT INTO parties (leader_id, created_at, go_port, go_mode, go_ts) VALUES (?, ?, 0, ?, 0)', [$uid, now_utc(), '']);
        $pid = (int)db()->lastInsertId();
        q('INSERT INTO party_members (party_id, user_id, joined_at) VALUES (?, ?, ?)', [$pid, $uid, now_utc()]);
        $p = party_of($uid);
    }
    $pid = (int)$p['id'];
    if (count(party_members($pid)) >= PARTY_MAX) {
        return 'Die Party ist voll (höchstens ' . PARTY_MAX . ').';
    }
    $other = party_of((int)$to['id']);
    if ($other && (int)$other['id'] === $pid) {
        return $to['username'] . ' ist schon in deiner Party.';
    }
    q('DELETE FROM party_invites WHERE party_id = ? AND to_id = ?', [$pid, $to['id']]);
    q('INSERT INTO party_invites (party_id, from_id, to_id, created_at) VALUES (?, ?, ?, ?)', [$pid, $uid, $to['id'], now_utc()]);
    return null;
}

function party_answer(int $uid, int $inviteId, bool $accept): ?string
{
    $inv = q('SELECT * FROM party_invites WHERE id = ? AND to_id = ?', [$inviteId, $uid])->fetch();
    if (!$inv) {
        return 'Die Einladung gibt es nicht mehr.';
    }
    q('DELETE FROM party_invites WHERE id = ?', [$inviteId]);
    if (!$accept) {
        return null;
    }
    $p = q('SELECT * FROM parties WHERE id = ?', [$inv['party_id']])->fetch();
    if (!$p) {
        return 'Die Party gibt es nicht mehr.';
    }
    if (count(party_members((int)$p['id'])) >= PARTY_MAX) {
        return 'Die Party ist inzwischen voll.';
    }
    party_leave($uid);
    q('INSERT INTO party_members (party_id, user_id, joined_at) VALUES (?, ?, ?)', [$p['id'], $uid, now_utc()]);
    return null;
}

// Zustand für das Spiel: Party, offene Einladungen
function social_json(int $uid): array
{
    $out = ['party' => null, 'invites' => []];
    $p = party_of($uid);
    if ($p) {
        $mem = [];
        foreach (party_members((int)$p['id']) as $m) {
            $mem[] = ['name' => $m['username'], 'online' => is_online((int)$m['id']), 'leader' => (int)$m['id'] === (int)$p['leader_id']];
        }
        $out['party'] = ['id' => (int)$p['id'], 'leader' => (int)$p['leader_id'] === $uid, 'members' => $mem,
            'go' => ['port' => (int)$p['go_port'], 'mode' => $p['go_mode'], 'ts' => (int)$p['go_ts']]];
    }
    $since = gmdate('Y-m-d H:i:s', time() - 300);
    foreach (q('SELECT i.id, u.username FROM party_invites i JOIN users u ON u.id = i.from_id WHERE i.to_id = ? AND i.created_at > ? ORDER BY i.id', [$uid, $since])->fetchAll() as $i) {
        $out['invites'][] = ['id' => (int)$i['id'], 'from' => $i['username']];
    }
    $out['room_invites'] = room_invites_json($uid);
    $out['friends'] = friends_json($uid);
    return $out;
}

// ---------- Räume ----------

function rooms_read(): array
{
    $out = [];
    foreach (glob(rooms_dir() . '/*.json') ?: [] as $f) {
        $j = json_decode((string)@file_get_contents($f), true);
        if (is_array($j) && (int)($j['t'] ?? 0) > time() - ROOM_STALE_SECS) {
            $out[(int)$j['port']] = $j;
        }
    }
    return $out;
}

// Passenden Casual-Raum wählen: gleicher Modus in der Wartephase mit genug Platz, sonst ein freier Raum.
// $wait (Dennis 20.12.): Die Suche darf bis zu 30 s dauern, damit nicht jeder Spieler einen eigenen
// Raum aufmacht. Solange das Spiel mit wait=true fragt, gibt es nur einen Raum, in dem schon jemand
// ist (oder der für jemanden reserviert ist). Suchen gerade mehrere denselben Modus, macht der
// Wartende mit der ältesten Suche sofort einen Raum auf, die anderen finden ihn beim nächsten Abfragen.
// Rückgabe: Port, 0 = weiter warten, null = kein Raum frei.
function matchmake(string $mode, int $size, array $exclude, bool $wait = false, int $uid = 0): ?int
{
    q('DELETE FROM room_reservations WHERE until_ts < ?', [time()]);
    q('DELETE FROM mm_search WHERE seen_ts < ?', [time() - MM_SEARCH_STALE]);
    $res = [];
    foreach (q('SELECT * FROM room_reservations')->fetchAll() as $r) {
        $res[(int)$r['port']][] = $r;
    }
    $best = null;
    $bestPlayers = -1;
    $free = null;
    // Spieler meiden (Dennis 20.12.): Räume mit jemandem, den ich (oder meine Party) meide oder der
    // mich meidet, nur nehmen, wenn sonst gar kein Raum geht.
    $avoid = $uid > 0 ? mm_avoid_pairs($uid) : [];
    $bestAvoid = null;
    $bestAvoidPlayers = -1;
    $avoidUsers = [];   // user_id => true, für die Wartenden-Liste unten
    foreach ($res as $list) {
        foreach ($list as $x) {
            if (isset($avoid[(int)($x['user_id'] ?? 0)])) {
                $avoidUsers[(int)$x['port']] = true;
            }
        }
    }
    $avoidNames = array_flip(array_values($avoid));
    foreach (rooms_read() as $port => $r) {
        if (($r['room'] ?? '') !== 'casual' || in_array($port, $exclude, true)) {
            continue;
        }
        $clash = isset($avoidUsers[$port]);
        foreach ((array)($r['names'] ?? []) as $nm) {
            if (isset($avoidNames[mb_strtolower((string)$nm)])) {
                $clash = true;
            }
        }
        $reserved = 0;
        $resMode = '';
        foreach ($res[$port] ?? [] as $x) {
            $reserved += (int)$x['size'];
            $resMode = $x['mode'];
        }
        $phase = (string)($r['phase'] ?? 'idle');
        $rmode = $phase === 'idle' ? $resMode : (string)($r['mode'] ?? '');
        $count = (int)($r['players'] ?? 0) + $reserved;
        if ($count + $size > (int)($r['cap'] ?? 8)) {
            continue;
        }
        if ($clash) {
            if ($rmode === $mode && ($phase === 'wait' || $phase === 'idle') && $count > $bestAvoidPlayers) {
                $bestAvoid = $port;
                $bestAvoidPlayers = $count;
            }
            continue;
        }
        if ($rmode === $mode && ($phase === 'wait' || $phase === 'idle')) {
            if ($count > $bestPlayers) {
                $best = $port;
                $bestPlayers = $count;
            }
        } elseif ($phase === 'idle' && $rmode === '' && $free === null) {
            $free = $port;
        }
    }
    $port = $best;
    if ($port === null && $wait && $uid > 0) {
        // Suche merken und schauen, ob noch jemand denselben Modus sucht
        $mine = q('SELECT * FROM mm_search WHERE user_id = ?', [$uid])->fetch();
        if ($mine && $mine['mode'] === $mode) {
            q('UPDATE mm_search SET seen_ts = ?, size = ? WHERE user_id = ?', [time(), $size, $uid]);
            $since = (int)$mine['since_ts'];
        } else {
            q('DELETE FROM mm_search WHERE user_id = ?', [$uid]);
            q('INSERT INTO mm_search (user_id, mode, size, since_ts, seen_ts) VALUES (?, ?, ?, ?, ?)', [$uid, $mode, $size, time(), time()]);
            $since = time();
        }
        $first = true;
        $others = 0;
        foreach (q('SELECT user_id, since_ts FROM mm_search WHERE mode = ? AND user_id <> ?', [$mode, $uid])->fetchAll() as $o) {
            if (isset($avoid[(int)$o['user_id']])) {
                continue;   // gemieden: nicht auf ihn warten
            }
            $others++;
            $os = (int)$o['since_ts'];
            if ($os < $since || ($os === $since && (int)$o['user_id'] < $uid)) {
                $first = false;
            }
        }
        if ($others === 0 || !$first) {
            return 0;   // allein oder ein anderer macht den Raum auf: weiter warten
        }
        $port = $free;
        if ($port === null) {
            return 0;   // gerade kein Raum frei: weiter warten
        }
    } elseif ($port === null && !$wait) {
        $port = $free ?? $bestAvoid;   // lieber mit Gemiedenen als gar nicht fahren
    }
    if ($uid > 0) {
        q('DELETE FROM mm_search WHERE user_id = ?', [$uid]);
    }
    if ($port !== null) {
        q('INSERT INTO room_reservations (port, mode, size, until_ts, user_id) VALUES (?, ?, ?, ?, ?)', [$port, $mode, $size, time() + RESERVE_SECS, $uid]);
    }
    return $port;
}

// Gemiedene für die Raumwahl: alle Party-Mitglieder zählen mit
function mm_avoid_pairs(int $uid): array
{
    $ids = [$uid];
    $p = party_of($uid);
    if ($p) {
        foreach (party_members((int)$p['id']) as $m) {
            $ids[] = (int)$m['id'];
        }
    }
    $out = [];
    foreach (array_unique($ids) as $id) {
        $out += avoid_pairs($id);
    }
    foreach ($ids as $id) {
        unset($out[$id]);   // eigene Party-Mitglieder nie ausschließen
    }
    return $out;
}

// ---------- Mit Freunden: private Räume mit Raumcode (Dennis 20.12.) ----------
// Wer einen Raum erstellt, bekommt einen freien Freundesraum (eigener Godot-Prozess) und einen
// Code. Der Code wird erst hier kurz reserviert ("f:CODE"), danach meldet der Raum-Server ihn
// selbst in seiner Statusdatei. Ohne passenden Code lässt der Server niemanden hinein.

const FRIEND_CODE_CHARS = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
const FRIEND_CODE_LEN = 5;
const FRIEND_RESERVE_SECS = 60;
const ROOM_INVITE_SECS = 300;

function friend_code_clean(string $code): string
{
    return strtoupper(preg_replace('/[^A-Za-z0-9]/', '', $code) ?? '');
}

function friend_reservations(): array
{
    q('DELETE FROM room_reservations WHERE until_ts < ?', [time()]);
    $out = [];
    foreach (q('SELECT * FROM room_reservations')->fetchAll() as $r) {
        $out[(int)$r['port']][] = $r;
    }
    return $out;
}

// Raum-Port zu einem Code (null = gibt es nicht oder voll)
function friend_room_port(string $code): ?int
{
    $code = friend_code_clean($code);
    if (strlen($code) !== FRIEND_CODE_LEN) {
        return null;
    }
    foreach (rooms_read() as $port => $r) {
        if (($r['room'] ?? '') === 'friends' && (string)($r['code'] ?? '') === $code) {
            return (int)($r['players'] ?? 0) < (int)($r['cap'] ?? 8) ? $port : null;
        }
    }
    foreach (friend_reservations() as $port => $list) {
        foreach ($list as $x) {
            if ($x['mode'] === 'f:' . $code) {
                return $port;
            }
        }
    }
    return null;
}

// Neuen Raum anlegen: [port, code] oder null, wenn alle Freundesräume belegt sind
function friend_room_create(int $uid): ?array
{
    $res = friend_reservations();
    $used = [];
    $free = null;
    $rooms = rooms_read();
    ksort($rooms);
    foreach ($rooms as $port => $r) {
        if (($r['room'] ?? '') !== 'friends') {
            continue;
        }
        if ((string)($r['code'] ?? '') !== '') {
            $used[(string)$r['code']] = true;
        }
        if ($free === null && ($r['phase'] ?? '') === 'idle' && (int)($r['players'] ?? 0) === 0 && empty($res[$port])) {
            $free = $port;
        }
    }
    if ($free === null) {
        return null;
    }
    foreach ($res as $list) {
        foreach ($list as $x) {
            $used[substr((string)$x['mode'], 2)] = true;
        }
    }
    do {
        $code = '';
        for ($i = 0; $i < FRIEND_CODE_LEN; $i++) {
            $code .= FRIEND_CODE_CHARS[random_int(0, strlen(FRIEND_CODE_CHARS) - 1)];
        }
    } while (isset($used[$code]));
    q('INSERT INTO room_reservations (port, mode, size, until_ts) VALUES (?, ?, ?, ?)', [$free, 'f:' . $code, 1, time() + FRIEND_RESERVE_SECS]);
    // Party-Leiter: Mitglieder kommen automatisch mit
    $p = party_of($uid);
    if ($p && (int)$p['leader_id'] === $uid) {
        q('UPDATE parties SET go_port = ?, go_mode = ?, go_ts = ? WHERE id = ?', [$free, 'friends:' . $code, time(), $p['id']]);
    }
    return [$free, $code];
}

function room_invite(int $uid, string $name, string $code): ?string
{
    $code = friend_code_clean($code);
    if (friend_room_port($code) === null) {
        return 'Dein Raum ist nicht mehr offen.';
    }
    $to = q('SELECT id, username FROM users WHERE LOWER(username) = LOWER(?)', [trim($name)])->fetch();
    if (!$to) {
        return 'Keinen Fahrer mit diesem Namen gefunden.';
    }
    if ((int)$to['id'] === $uid) {
        return 'Dich selbst musst du nicht einladen.';
    }
    if (!is_online((int)$to['id'])) {
        return $to['username'] . ' ist gerade nicht im Spiel.';
    }
    q('DELETE FROM room_invites WHERE to_id = ? AND from_id = ?', [$to['id'], $uid]);
    q('INSERT INTO room_invites (from_id, to_id, code, created_at) VALUES (?, ?, ?, ?)', [$uid, $to['id'], $code, now_utc()]);
    return null;
}

// Einladung annehmen/ablehnen. Annehmen: ['port', 'code'] oder ['error']
function room_invite_answer(int $uid, int $id, bool $accept): array
{
    $inv = q('SELECT * FROM room_invites WHERE id = ? AND to_id = ?', [$id, $uid])->fetch();
    q('DELETE FROM room_invites WHERE id = ? AND to_id = ?', [$id, $uid]);
    if (!$accept) {
        return [];
    }
    if (!$inv) {
        return ['error' => 'Die Einladung gibt es nicht mehr.'];
    }
    $port = friend_room_port((string)$inv['code']);
    if ($port === null) {
        return ['error' => 'Der Raum ist nicht mehr offen oder voll.'];
    }
    return ['port' => $port, 'code' => (string)$inv['code']];
}

function room_invites_json(int $uid): array
{
    $out = [];
    $since = gmdate('Y-m-d H:i:s', time() - ROOM_INVITE_SECS);
    q('DELETE FROM room_invites WHERE created_at < ?', [$since]);
    foreach (q('SELECT i.id, i.code, u.username FROM room_invites i JOIN users u ON u.id = i.from_id WHERE i.to_id = ? ORDER BY i.id', [$uid])->fetchAll() as $i) {
        $out[] = ['id' => (int)$i['id'], 'from' => $i['username'], 'code' => $i['code']];
    }
    return $out;
}
