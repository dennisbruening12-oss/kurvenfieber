<?php
declare(strict_types=1);
require_once __DIR__ . '/twitch.php';   // setting() / set_setting()

// Auto-Modus für Anmeldungen: solange er läuft, sind neue Konten sofort bestätigte Tester.
// Einstellung auto_approve: '' = aus, 'immer' = bis zum Ausschalten, sonst Endzeit als Unix-Zeit.

const AUTO_DAUER = [
    'immer' => 'Bis ich ausschalte',
    '1' => '1 Stunde',
    '2' => '2 Stunden',
    '4' => '4 Stunden',
    '8' => '8 Stunden',
];

function auto_approve_active(): bool
{
    $v = setting('auto_approve');
    return $v === 'immer' || (ctype_digit($v) && time() < (int)$v);
}

// Endzeit als Unix-Zeit, 0 = kein festes Ende (oder aus).
function auto_approve_until(): int
{
    $v = setting('auto_approve');
    return ctype_digit($v) ? (int)$v : 0;
}

function auto_approve_start(string $dauer): void
{
    set_setting('auto_approve', $dauer === 'immer' ? 'immer' : (string)(time() + (int)$dauer * 3600));
}

function auto_approve_stop(): void
{
    set_setting('auto_approve', '');
}

// Bestätigt alle noch offenen Anfragen (abgelehnte bleiben abgelehnt). Ergebnis: Anzahl.
function approve_all_open(): int
{
    return q("UPDATE users SET alpha_status = 'bestaetigt', decided_at = ? WHERE alpha_status = 'offen' AND role <> 'admin'", [now_utc()])->rowCount();
}
