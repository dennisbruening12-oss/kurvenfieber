<?php
declare(strict_types=1);
require __DIR__ . '/../app/bootstrap.php';

$u = require_login();
$isAdmin = $u['role'] === 'admin';

if (!$isAdmin && $u['alpha_status'] !== 'bestaetigt') {
    flash('info', 'Der Download ist nur für bestätigte Tester.');
    redirect('/konto.php');
}
if (!$isAdmin && !is_released()) {
    flash('info', 'Der Download startet am 23.12.2026 um 17:00 Uhr.');
    redirect('/konto.php');
}

$file = (string)cfg('download_file');
if (!is_file($file)) {
    flash('error', 'Die Spieldatei wird gerade hochgeladen. Bitte versuche es in ein paar Minuten noch einmal.');
    redirect('/konto.php');
}

q('UPDATE users SET downloads = downloads + 1 WHERE id = ?', [$u['id']]);

$name = (string)cfg('download_name', basename($file));
header('Content-Type: application/zip');
header('Content-Disposition: attachment; filename="' . str_replace('"', '', $name) . '"');
header('Cache-Control: private, no-store');

if (cfg('download_x_accel', false)) {
    // Nginx liefert die Datei aus dem internen Ort /_spieldatei/ aus (siehe nginx-Beispiel).
    header('X-Accel-Redirect: /_spieldatei/' . rawurlencode(basename($file)));
    exit;
}

header('Content-Length: ' . filesize($file));
while (ob_get_level()) {
    ob_end_clean();
}
readfile($file);
