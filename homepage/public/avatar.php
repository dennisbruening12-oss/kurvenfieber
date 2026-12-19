<?php
declare(strict_types=1);
// Profilbild eines Fahrers (öffentlich, wie im Spiel sichtbar)
require __DIR__ . '/../app/bootstrap.php';
require __DIR__ . '/../app/game_profile.php';

$uid = (int)($_GET['u'] ?? 0);
$f = avatar_file($uid);
if ($uid <= 0 || !is_file($f)) {
    http_response_code(404);
    exit;
}
header('Content-Type: image/png');
header('Cache-Control: public, max-age=300');
header('Content-Length: ' . filesize($f));
readfile($f);
