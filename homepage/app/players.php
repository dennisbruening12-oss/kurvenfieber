<?php
declare(strict_types=1);

// Übersicht "Spieler" in der Verwaltung (Dennis 23.12.): wer hat geladen, wie lange gespielt, wer ist online.
// Quellen: users.downloads, api_tokens (Anmeldung im Launcher/Spiel), presence (Anwesenheit),
// game_stats (schickt das Spiel nach jedem beendeten Rennen).

require_once __DIR__ . '/social.php';

const PLAYER_FILTERS = ['alle' => 'Alle', 'online' => 'Online', 'nie' => 'Geladen, nie gestartet'];

// Alle Konten, die das Spiel geladen oder gestartet haben; wer online ist zuerst, dann nach letztem Besuch.
function players_all(): array
{
    $rows = q('SELECT u.id, u.username, u.email, u.role, u.downloads, u.first_download, p.last_seen, p.state, g.data,
            (SELECT MIN(t.created_at) FROM api_tokens t WHERE t.user_id = u.id) AS first_login
        FROM users u LEFT JOIN presence p ON p.user_id = u.id LEFT JOIN game_stats g ON g.user_id = u.id')->fetchAll();
    $out = [];
    foreach ($rows as $r) {
        if ((int)$r['downloads'] === 0 && $r['last_seen'] === null && $r['first_login'] === null) {
            continue;
        }
        $online = $r['last_seen'] !== null && strtotime($r['last_seen'] . ' UTC') > time() - ONLINE_SECS;
        $r['status'] = !$online ? 'offline' : ($r['state'] === 'race' ? 'race' : 'menu');
        $r += player_stats((string)($r['data'] ?? ''));
        unset($r['data']);
        $out[] = $r;
    }
    usort($out, fn($a, $b) => [$b['status'] !== 'offline', (string)$b['last_seen'], (int)$b['downloads']]
        <=> [$a['status'] !== 'offline', (string)$a['last_seen'], (int)$a['downloads']]);
    return $out;
}

// Spielzeit (Sekunden) und beendete Rennen. Die Daten kommen vom PC des Spielers, deshalb nur Zahlen annehmen.
// playtime = null: Das Spiel hat noch keine Statistik geschickt.
function player_stats(string $json): array
{
    $d = json_decode($json, true);
    $num = fn($v) => is_numeric($v) ? max(0.0, (float)$v) : 0.0;
    $races = 0;
    if (is_array($d) && is_array($d['modes'] ?? null)) {
        foreach ($d['modes'] as $m) {
            $races += (int)$num(is_array($m) ? ($m['races'] ?? 0) : 0);
        }
    }
    return ['playtime' => is_array($d) && isset($d['playtime']) ? $num($d['playtime']) : null, 'races' => $races];
}

function players_filter(array $players, string $filter, string $search): array
{
    return array_values(array_filter($players, function ($p) use ($filter, $search) {
        if ($filter === 'online' && $p['status'] === 'offline') {
            return false;
        }
        if ($filter === 'nie' && $p['last_seen'] !== null) {
            return false;
        }
        return $search === '' || mb_stripos($p['username'] . ' ' . $p['email'], $search) !== false;
    }));
}

function de_duration(float $secs): string
{
    $min = (int)floor($secs / 60);
    return $min < 60 ? $min . ' min' : intdiv($min, 60) . ' h ' . $min % 60 . ' min';
}
