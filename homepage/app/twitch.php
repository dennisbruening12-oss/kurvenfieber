<?php
declare(strict_types=1);

// Twitch-Live-Hinweis: Kanal und Modus stehen in der Tabelle settings (einstellbar in der Verwaltung).
// Modus "auto": der Server fragt höchstens einmal pro Minute bei decapi.me nach, ob der Kanal live ist
// (kein Twitch-Entwicklerkonto nötig). Besucher-Browser fragen nur unsere eigene Seite (/live.php).

const TWITCH_MODES = [
    'auto' => 'Automatisch (zeigen, wenn ich live bin)',
    'an' => 'Immer zeigen',
    'aus' => 'Aus',
];

function setting(string $key, string $default = ''): string
{
    try {
        $v = q('SELECT v FROM settings WHERE k = ?', [$key])->fetchColumn();
    } catch (Throwable $e) {
        return $default;   // Tabelle fehlt noch (Installationsskript noch nicht gelaufen)
    }
    return $v === false ? $default : (string)$v;
}

function set_setting(string $key, string $value): void
{
    q('DELETE FROM settings WHERE k = ?', [$key]);
    q('INSERT INTO settings (k, v) VALUES (?, ?)', [$key, $value]);
}

function twitch_channel(): string
{
    return setting('twitch_channel', (string)cfg('twitch_channel', ''));
}

function twitch_mode(): string
{
    $m = setting('twitch_mode', 'auto');
    return isset(TWITCH_MODES[$m]) ? $m : 'auto';
}

function twitch_url(): string
{
    $c = twitch_channel();
    return $c === '' ? '' : 'https://www.twitch.tv/' . rawurlencode($c);
}

// Fragt den Live-Status ab. Ergebnis: true/false, null = Abfrage fehlgeschlagen.
function twitch_check_remote(string $channel): ?bool
{
    $ctx = stream_context_create(['http' => [
        'timeout' => 4,
        'ignore_errors' => true,
        'header' => "User-Agent: Kurvenfieber-Homepage\r\n",
    ]]);
    $body = @file_get_contents('https://decapi.me/twitch/uptime/' . rawurlencode($channel), false, $ctx);
    if ($body === false) {
        return null;
    }
    $body = strtolower(trim($body));
    // Live: z. B. "1 hour, 5 minutes, 3 seconds". Offline: "<kanal> is offline". Sonst Fehlermeldung.
    if (preg_match('/^\d+ (day|hour|minute|second)s?/', $body)) {
        return true;
    }
    if (str_contains($body, 'offline')) {
        return false;
    }
    return null;
}

function twitch_is_live(): bool
{
    $mode = twitch_mode();
    $channel = twitch_channel();
    if ($channel === '' || $mode === 'aus') {
        return false;
    }
    if ($mode === 'an') {
        return true;
    }
    $cache = sys_get_temp_dir() . '/kf_twitch_' . md5($channel) . '.json';
    $c = @json_decode((string)@file_get_contents($cache), true);
    if (is_array($c) && time() - (int)($c['t'] ?? 0) < 60) {
        return (bool)$c['live'];
    }
    $live = twitch_check_remote($channel);
    if ($live === null) {
        $live = is_array($c) ? (bool)$c['live'] : false;   // bei Fehler letzten Stand behalten
    }
    @file_put_contents($cache, json_encode(['t' => time(), 'live' => $live]), LOCK_EX);
    return $live;
}

// Geplante Streams: am selben Tag (deutsche Zeit) auf der Seite angekündigt,
// bis 4 Stunden nach dem geplanten Start.
function twitch_planned_today(): ?array
{
    $tz = new DateTimeZone(cfg('timezone', 'Europe/Berlin'));
    $now = new DateTimeImmutable('now', $tz);
    $dayEnd = $now->setTime(23, 59, 59)->setTimezone(new DateTimeZone('UTC'))->format('Y-m-d H:i:s');
    $from = gmdate('Y-m-d H:i:s', time() - 4 * 3600);
    try {
        $row = q('SELECT * FROM streams WHERE start_at >= ? AND start_at <= ? ORDER BY start_at ASC LIMIT 1', [$from, $dayEnd])->fetch();
    } catch (Throwable $e) {
        return null;
    }
    if (!$row) {
        return null;
    }
    $start = (new DateTimeImmutable($row['start_at'], new DateTimeZone('UTC')))->setTimezone($tz);
    if ($start->format('Y-m-d') !== $now->format('Y-m-d')) {
        return null;
    }
    return [
        'time' => $start->format('H:i'),
        'title' => $row['title'],
        'info' => $row['info'],
        'started' => $start->getTimestamp() <= time(),
    ];
}
