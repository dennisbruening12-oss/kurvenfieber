<?php
declare(strict_types=1);
require __DIR__ . '/../app/bootstrap.php';

// Download des Setups (Kurvenfieber_Setup.exe = Installer + Launcher mit Auto-Update).
$u = require_login();

if ($u['role'] !== 'admin' && $u['alpha_status'] !== 'bestaetigt') {
    flash('info', 'Der Download ist nur für bestätigte Tester.');
    redirect('/konto.php');
}
if (!can_download($u)) {
    flash('info', 'Der Download startet am 23.12.2026 um 17:00 Uhr.');
    redirect('/konto.php');
}

$setup = 'Kurvenfieber_Setup.exe';
if (is_file(updates_dir() . '/' . $setup)) {
    q('UPDATE users SET downloads = downloads + 1 WHERE id = ?', [$u['id']]);
    send_update_file($setup, $setup);
}

// Alte Variante: Zip (falls noch kein Setup gebaut wurde)
$file = (string)cfg('download_file');
if (!is_file($file)) {
    flash('error', 'Die Spieldatei wird gerade hochgeladen. Bitte versuche es in ein paar Minuten noch einmal.');
    redirect('/konto.php');
}
q('UPDATE users SET downloads = downloads + 1 WHERE id = ?', [$u['id']]);
send_update_file(basename($file), (string)cfg('download_name', basename($file)));
