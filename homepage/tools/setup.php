<?php
declare(strict_types=1);

// Einrichtung über die Kommandozeile (nicht im Web erreichbar):
//   php tools/setup.php tabellen                 -> legt die Tabellen an (mehrfach ausführbar)
//   php tools/setup.php admin NAME EMAIL         -> legt ein Admin-Konto an oder macht ein Konto zum Admin
//                                                   (Passwort wird abgefragt)
//   php tools/setup.php passwort NAME            -> setzt ein neues Passwort für ein Konto

if (PHP_SAPI !== 'cli') {
    exit('Nur über die Kommandozeile.');
}
$_SERVER['REMOTE_ADDR'] = '127.0.0.1';
// Keine Sitzung im CLI-Betrieb nötig, bootstrap startet sie trotzdem gefahrlos.
@require __DIR__ . '/../app/bootstrap.php';

$cmd = $argv[1] ?? '';

function ask_password(): string
{
    if (getenv('KF_PASS')) {
        return (string)getenv('KF_PASS');
    }
    echo 'Passwort (mind. 10 Zeichen, wird nicht angezeigt): ';
    shell_exec('stty -echo');
    $p = trim((string)fgets(STDIN));
    shell_exec('stty echo');
    echo "\nNoch einmal: ";
    shell_exec('stty -echo');
    $p2 = trim((string)fgets(STDIN));
    shell_exec('stty echo');
    echo "\n";
    if ($p !== $p2) {
        exit("Passwörter stimmen nicht überein.\n");
    }
    if (strlen($p) < 10) {
        exit("Zu kurz.\n");
    }
    return $p;
}

if ($cmd === 'tabellen') {
    $mysql = db()->getAttribute(PDO::ATTR_DRIVER_NAME) === 'mysql';
    $id = $mysql ? 'INT UNSIGNED AUTO_INCREMENT PRIMARY KEY' : 'INTEGER PRIMARY KEY AUTOINCREMENT';
    $fk = $mysql ? 'INT UNSIGNED' : 'INTEGER';
    $tail = $mysql ? ' ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci' : '';
    $sql = [
        "CREATE TABLE IF NOT EXISTS users (
            id $id,
            username VARCHAR(24) NOT NULL UNIQUE,
            email VARCHAR(190) NOT NULL UNIQUE,
            password_hash VARCHAR(255) NOT NULL,
            role VARCHAR(10) NOT NULL DEFAULT 'user',
            alpha_status VARCHAR(12) NOT NULL DEFAULT 'offen',
            controller VARCHAR(12) NOT NULL DEFAULT '',
            discord VARCHAR(40) NOT NULL DEFAULT '',
            motivation TEXT,
            admin_note VARCHAR(255) NOT NULL DEFAULT '',
            created_at DATETIME NOT NULL,
            decided_at DATETIME NULL,
            last_login DATETIME NULL,
            downloads INT NOT NULL DEFAULT 0
        )$tail",
        "CREATE TABLE IF NOT EXISTS feedback (
            id $id,
            user_id $fk NOT NULL,
            category VARCHAR(16) NOT NULL,
            title VARCHAR(120) NOT NULL,
            body TEXT NOT NULL,
            status VARCHAR(12) NOT NULL DEFAULT 'offen',
            reward VARCHAR(120) NOT NULL DEFAULT '',
            admin_reply VARCHAR(500) NOT NULL DEFAULT '',
            created_at DATETIME NOT NULL,
            decided_at DATETIME NULL,
            FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
        )$tail",
        "CREATE TABLE IF NOT EXISTS api_tokens (
            id $id,
            user_id $fk NOT NULL,
            token_hash CHAR(64) NOT NULL UNIQUE,
            created_at DATETIME NOT NULL,
            last_used DATETIME NOT NULL,
            FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
        )$tail",
        "CREATE TABLE IF NOT EXISTS game_profiles (
            user_id $fk NOT NULL PRIMARY KEY,
            avatar INT NOT NULL DEFAULT 0,
            has_pic INT NOT NULL DEFAULT 0,
            banner VARCHAR(8) NOT NULL DEFAULT 'f5c518',
            banner_style INT NOT NULL DEFAULT 0,
            banner_id VARCHAR(32) NOT NULL DEFAULT '',
            title VARCHAR(32) NOT NULL DEFAULT 'neuling',
            banners_owned TEXT,
            titles_owned TEXT,
            updated_at DATETIME NOT NULL,
            FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
        )$tail",
        "CREATE TABLE IF NOT EXISTS presence (
            user_id $fk NOT NULL PRIMARY KEY,
            last_seen DATETIME NOT NULL,
            state VARCHAR(16) NOT NULL DEFAULT '',
            FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
        )$tail",
        "CREATE TABLE IF NOT EXISTS parties (
            id $id,
            leader_id $fk NOT NULL,
            created_at DATETIME NOT NULL,
            go_port INT NOT NULL DEFAULT 0,
            go_mode VARCHAR(16) NOT NULL DEFAULT '',
            go_ts INT NOT NULL DEFAULT 0
        )$tail",
        "CREATE TABLE IF NOT EXISTS party_members (
            party_id $fk NOT NULL,
            user_id $fk NOT NULL PRIMARY KEY,
            joined_at DATETIME NOT NULL,
            FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
        )$tail",
        "CREATE TABLE IF NOT EXISTS party_invites (
            id $id,
            party_id $fk NOT NULL,
            from_id $fk NOT NULL,
            to_id $fk NOT NULL,
            created_at DATETIME NOT NULL
        )$tail",
        "CREATE TABLE IF NOT EXISTS room_reservations (
            id $id,
            port INT NOT NULL,
            mode VARCHAR(16) NOT NULL,
            size INT NOT NULL,
            until_ts INT NOT NULL,
            user_id INT NOT NULL DEFAULT 0
        )$tail",
        "CREATE TABLE IF NOT EXISTS mm_search (
            user_id $fk NOT NULL PRIMARY KEY,
            mode VARCHAR(16) NOT NULL,
            size INT NOT NULL,
            since_ts INT NOT NULL,
            seen_ts INT NOT NULL
        )$tail",
        "CREATE TABLE IF NOT EXISTS room_invites (
            id $id,
            from_id $fk NOT NULL,
            to_id $fk NOT NULL,
            code VARCHAR(8) NOT NULL,
            created_at DATETIME NOT NULL
        )$tail",
        "CREATE TABLE IF NOT EXISTS game_stats (
            user_id $fk NOT NULL PRIMARY KEY,
            data TEXT,
            updated_at DATETIME NOT NULL,
            FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
        )$tail",
        "CREATE TABLE IF NOT EXISTS friendships (
            user_id $fk NOT NULL,
            friend_id $fk NOT NULL,
            created_at DATETIME NOT NULL,
            PRIMARY KEY (user_id, friend_id),
            FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
            FOREIGN KEY (friend_id) REFERENCES users(id) ON DELETE CASCADE
        )$tail",
        "CREATE TABLE IF NOT EXISTS friend_requests (
            id $id,
            from_id $fk NOT NULL,
            to_id $fk NOT NULL,
            created_at DATETIME NOT NULL,
            FOREIGN KEY (from_id) REFERENCES users(id) ON DELETE CASCADE,
            FOREIGN KEY (to_id) REFERENCES users(id) ON DELETE CASCADE
        )$tail",
        "CREATE TABLE IF NOT EXISTS avoids (
            user_id $fk NOT NULL,
            avoid_id $fk NOT NULL,
            created_at DATETIME NOT NULL,
            PRIMARY KEY (user_id, avoid_id),
            FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
            FOREIGN KEY (avoid_id) REFERENCES users(id) ON DELETE CASCADE
        )$tail",
        "CREATE TABLE IF NOT EXISTS streams (
            id $id,
            start_at DATETIME NOT NULL,
            title VARCHAR(120) NOT NULL,
            info VARCHAR(500) NOT NULL DEFAULT ''
        )$tail",
        "CREATE TABLE IF NOT EXISTS settings (
            k VARCHAR(40) NOT NULL PRIMARY KEY,
            v VARCHAR(255) NOT NULL DEFAULT ''
        )$tail",
        "CREATE TABLE IF NOT EXISTS attempts (
            id $id,
            ip VARCHAR(45) NOT NULL,
            kind VARCHAR(12) NOT NULL,
            created_at DATETIME NOT NULL
        )$tail",
    ];
    foreach ($sql as $s) {
        db()->exec($s);
    }
    // Nachträgliche Spalten. Nur "gibt es schon" wird übergangen; jeder andere Fehler
    // (z. B. fehlendes ALTER-Recht) bricht laut ab, sonst fehlen Spalten unbemerkt.
    $addCols = [
        // Feedback-Belohnungen zum Abholen im Spiel (20.12.): Art, Menge, Gegenstand, Fahrzeug, abgeholt
        ['feedback', 'reward_kind', "VARCHAR(12) NOT NULL DEFAULT ''"],
        ['feedback', 'reward_amount', 'INT NOT NULL DEFAULT 0'],
        ['feedback', 'reward_item', "VARCHAR(48) NOT NULL DEFAULT ''"],
        ['feedback', 'reward_veh', "VARCHAR(24) NOT NULL DEFAULT ''"],
        ['feedback', 'claimed_at', 'DATETIME NULL'],
        // Freundesystem 20.12.
        ['room_reservations', 'user_id', 'INT NOT NULL DEFAULT 0'],
        // Vorab-Zugang zum Download vor dem Start der Closed Alpha (Freunde), 20.12.
        ['users', 'early_access', 'INT NOT NULL DEFAULT 0'],
        // Zeitpunkt des ersten Downloads für die Übersicht "Spieler", 23.12.
        ['users', 'first_download', 'DATETIME NULL'],
    ];
    foreach ($addCols as [$table, $col, $def]) {
        try {
            db()->query("SELECT $col FROM $table LIMIT 1");
            continue;   // Spalte gibt es schon
        } catch (Throwable $e) {
            // fehlt: anlegen
        }
        try {
            db()->exec("ALTER TABLE $table ADD COLUMN $col $def");
            echo "Spalte $table.$col angelegt.\n";
        } catch (Throwable $e) {
            fwrite(STDERR, "FEHLER: Spalte $table.$col konnte nicht angelegt werden: " . $e->getMessage() . "\n");
            exit(1);
        }
    }
    try {
        db()->exec('CREATE INDEX idx_attempts ON attempts (ip, kind, created_at)');
    } catch (Throwable $e) {
        // Index gibt es schon.
    }
    echo "Tabellen sind bereit.\n";
    exit;
}

if ($cmd === 'admin') {
    $name = $argv[2] ?? '';
    $mail = strtolower($argv[3] ?? '');
    if ($name === '' || !filter_var($mail, FILTER_VALIDATE_EMAIL)) {
        exit("Aufruf: php tools/setup.php admin NAME EMAIL\n");
    }
    $u = q('SELECT id FROM users WHERE username = ? OR email = ?', [$name, $mail])->fetch();
    if ($u) {
        q("UPDATE users SET role = 'admin', alpha_status = 'bestaetigt' WHERE id = ?", [$u['id']]);
        echo "Konto ist jetzt Admin.\n";
        exit;
    }
    $hash = password_hash(ask_password(), PASSWORD_DEFAULT);
    q("INSERT INTO users (username, email, password_hash, role, alpha_status, created_at, decided_at) VALUES (?, ?, ?, 'admin', 'bestaetigt', ?, ?)",
        [$name, $mail, $hash, now_utc(), now_utc()]);
    echo "Admin-Konto angelegt.\n";
    exit;
}

if ($cmd === 'hat-admin') {
    $n = (int)q("SELECT COUNT(*) FROM users WHERE role = 'admin'")->fetchColumn();
    echo $n > 0 ? "ja\n" : "nein\n";
    exit($n > 0 ? 0 : 1);
}

if ($cmd === 'passwort') {
    $name = $argv[2] ?? '';
    $u = q('SELECT id FROM users WHERE username = ?', [$name])->fetch();
    if (!$u) {
        exit("Konto nicht gefunden.\n");
    }
    q('UPDATE users SET password_hash = ? WHERE id = ?', [password_hash(ask_password(), PASSWORD_DEFAULT), $u['id']]);
    echo "Passwort geändert.\n";
    exit;
}

echo "Befehle: tabellen | admin NAME EMAIL | passwort NAME\n";
