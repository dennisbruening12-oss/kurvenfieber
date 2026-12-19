<?php
// Kurvenfieber Homepage: Einstellungen.
// Kopie als config.php anlegen (liegt NICHT im Web-Ordner und NICHT in Git).
return [
    // Datenbank. Auf dem Server MariaDB, lokal zum Testen geht auch SQLite.
    'db_dsn'  => 'mysql:host=localhost;dbname=kurvenfieber_web;charset=utf8mb4',
    'db_user' => 'kurvenfieber_web',
    'db_pass' => 'HIER_STARKES_PASSWORT',
    // Lokal: 'db_dsn' => 'sqlite:' . __DIR__ . '/storage/dev.sqlite',

    // Start der Closed Alpha (deutsche Zeit). Ab dann gibt es den Download.
    'release_at' => '2026-12-23 17:00:00',
    'timezone'   => 'Europe/Berlin',

    // Spieldatei für den Download (außerhalb des Web-Ordners).
    'download_file' => __DIR__ . '/storage/downloads/Kurvenfieber_ClosedAlpha.zip',
    'download_name' => 'Kurvenfieber_ClosedAlpha.zip',
    // true = Nginx liefert die Datei aus (schneller, siehe nginx-Beispiel), false = PHP liefert aus.
    'download_x_accel' => true,

    // Adresse der Seite (für Links und Cookies).
    'base_url' => 'https://kurvenfieber.eu',
    // Cookies nur über HTTPS (lokal ohne HTTPS auf false stellen).
    'secure_cookies' => true,

    // Einladungslink zum Discord-Server (leer = kein Discord-Link auf der Seite).
    'discord_url' => 'https://discord.gg/pj3VPcMCsT',

    // Ordner, in den die Raum-Server des Spiels ihren Zustand schreiben (Matchmaking für Casual).
    'rooms_dir' => '/var/lib/kurvenfieber/rooms',

    // Registrierung offen?
    'registration_open' => true,

    // Impressum (Pflicht in Deutschland). Bitte ausfüllen.
    'impressum' => [
        'name'    => 'Vorname Nachname',
        'strasse' => 'Straße Hausnummer',
        'ort'     => 'PLZ Ort',
        'email'   => 'kontakt@kurvenfieber.eu',
    ],
];
