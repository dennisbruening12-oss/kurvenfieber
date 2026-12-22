<?php
declare(strict_types=1);
// Kleine Abfrage für die Seite: ist der Twitch-Kanal gerade live?
require __DIR__ . '/../app/bootstrap.php';
require __DIR__ . '/../app/twitch.php';

session_write_close();
header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: public, max-age=30');
$live = twitch_is_live();
$plan = twitch_channel() !== '' && twitch_mode() !== 'aus' ? twitch_planned_today() : null;
echo json_encode(['live' => $live, 'url' => twitch_url(), 'plan' => $plan]);
