<?php
declare(strict_types=1);

// Spielprofil (Name = Fahrername, Bild, Banner, Titel), gemeinsam für Homepage und Spiel.
// Das Spiel meldet sich über /api.php an und gleicht das Profil ab (neuere Änderung gewinnt).

require_once __DIR__ . '/game_data.php';

const AVATAR_DIR = KF_ROOT . '/storage/avatars';
const AVATAR_MAX_BYTES = 2 * 1024 * 1024;

function gp_defaults(): array
{
    return ['avatar' => 0, 'has_pic' => 0, 'banner' => 'f5c518', 'banner_style' => 0, 'banner_id' => '', 'title' => 'neuling',
        'banners_owned' => '[]', 'titles_owned' => '["neuling"]', 'updated_at' => '2000-01-01 00:00:00'];
}

function gp_get(int $uid): array
{
    $row = q('SELECT * FROM game_profiles WHERE user_id = ?', [$uid])->fetch();
    return $row ? array_merge(gp_defaults(), $row) : gp_defaults() + ['user_id' => $uid];
}

// Felder prüfen und speichern; gibt Fehlertexte zurück (leer = gespeichert)
function gp_save(int $uid, array $in): array
{
    $cur = gp_get($uid);
    $errs = [];
    $owned = json_decode((string)$cur['banners_owned'], true) ?: [];
    $titles = json_decode((string)$cur['titles_owned'], true) ?: ['neuling'];
    // Besitz kommt nur vom Spiel (dort wird freigespielt)
    if (isset($in['banners_owned']) && is_array($in['banners_owned'])) {
        $owned = array_values(array_filter($in['banners_owned'], fn($b) => is_string($b) && isset(GAME_BANNERS[$b])));
    }
    if (isset($in['titles_owned']) && is_array($in['titles_owned'])) {
        $titles = array_values(array_filter($in['titles_owned'], fn($t) => is_string($t) && isset(GAME_TITLES[$t])));
    }
    $f = [
        'avatar' => (int)$cur['avatar'], 'banner' => (string)$cur['banner'], 'banner_style' => (int)$cur['banner_style'],
        'banner_id' => (string)$cur['banner_id'], 'title' => (string)$cur['title'],
    ];
    if (isset($in['avatar'])) {
        $f['avatar'] = max(0, min(63, (int)$in['avatar']));
    }
    if (isset($in['banner']) && in_array((string)$in['banner'], GAME_BANNER_COLORS, true)) {
        $f['banner'] = (string)$in['banner'];
    }
    if (isset($in['banner_style'])) {
        $f['banner_style'] = max(0, min(3, (int)$in['banner_style']));
    }
    if (isset($in['banner_id'])) {
        $b = (string)$in['banner_id'];
        if ($b === '' || in_array($b, $owned, true)) {
            $f['banner_id'] = $b;
        } else {
            $errs[] = 'Dieses Banner hast du im Spiel noch nicht freigeschaltet.';
        }
    }
    if (isset($in['title'])) {
        $t = (string)$in['title'];
        if (in_array($t, $titles, true)) {
            $f['title'] = $t;
        } else {
            $errs[] = 'Diesen Titel hast du im Spiel noch nicht freigespielt.';
        }
    }
    $stamp = now_utc();
    $params = [$f['avatar'], $f['banner'], $f['banner_style'], $f['banner_id'], $f['title'], json_encode($owned), json_encode($titles), $stamp];
    if (q('SELECT 1 FROM game_profiles WHERE user_id = ?', [$uid])->fetch()) {
        q('UPDATE game_profiles SET avatar = ?, banner = ?, banner_style = ?, banner_id = ?, title = ?, banners_owned = ?, titles_owned = ?, updated_at = ? WHERE user_id = ?',
            array_merge($params, [$uid]));
    } else {
        q('INSERT INTO game_profiles (avatar, banner, banner_style, banner_id, title, banners_owned, titles_owned, updated_at, user_id) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
            array_merge($params, [$uid]));
    }
    return $errs;
}

function gp_touch(int $uid): void
{
    gp_get($uid);
    if (!q('SELECT 1 FROM game_profiles WHERE user_id = ?', [$uid])->fetch()) {
        gp_save($uid, []);
    }
    q('UPDATE game_profiles SET updated_at = ? WHERE user_id = ?', [now_utc(), $uid]);
}

// Fahrername ändern (gleiche Regeln wie bei der Registrierung)
function gp_rename(int $uid, string $name): ?string
{
    $name = trim($name);
    if (!preg_match('/^[A-Za-z0-9ÄÖÜäöüß_.\-]{3,20}$/u', $name)) {
        return 'Der Name braucht 3 bis 20 Zeichen (Buchstaben, Zahlen, _ - .), ohne Leerzeichen.';
    }
    $other = q('SELECT id FROM users WHERE LOWER(username) = LOWER(?) AND id <> ?', [$name, $uid])->fetch();
    if ($other) {
        return 'Diesen Namen fährt schon jemand anderes.';
    }
    q('UPDATE users SET username = ? WHERE id = ?', [$name, $uid]);
    gp_touch($uid);
    return null;
}

function avatar_file(int $uid): string
{
    return AVATAR_DIR . '/' . $uid . '.png';
}

// Bild prüfen, quadratisch zuschneiden, 256 px PNG speichern
function gp_store_avatar(int $uid, string $bytes): ?string
{
    if (strlen($bytes) === 0 || strlen($bytes) > AVATAR_MAX_BYTES) {
        return 'Das Bild darf höchstens 2 MB groß sein.';
    }
    $info = @getimagesizefromstring($bytes);
    if (!$info || !in_array($info[2], [IMAGETYPE_PNG, IMAGETYPE_JPEG, IMAGETYPE_WEBP], true)) {
        return 'Bitte ein PNG-, JPG- oder WEBP-Bild hochladen.';
    }
    if ($info[0] > 6000 || $info[1] > 6000) {
        return 'Das Bild ist zu groß (max. 6000 × 6000 Pixel).';
    }
    $src = @imagecreatefromstring($bytes);
    if (!$src) {
        return 'Das Bild konnte nicht gelesen werden.';
    }
    $w = imagesx($src);
    $h = imagesy($src);
    $s = min($w, $h);
    $dst = imagecreatetruecolor(256, 256);
    imagealphablending($dst, false);
    imagesavealpha($dst, true);
    imagecopyresampled($dst, $src, 0, 0, intdiv($w - $s, 2), intdiv($h - $s, 2), 256, 256, $s, $s);
    if (!is_dir(AVATAR_DIR)) {
        @mkdir(AVATAR_DIR, 0770, true);
    }
    if (!imagepng($dst, avatar_file($uid))) {
        return 'Das Bild konnte nicht gespeichert werden.';
    }
    q('UPDATE game_profiles SET has_pic = 1 WHERE user_id = ?', [$uid]);
    gp_touch($uid);
    q('UPDATE game_profiles SET has_pic = 1 WHERE user_id = ?', [$uid]);
    return null;
}

function gp_remove_avatar(int $uid): void
{
    @unlink(avatar_file($uid));
    gp_touch($uid);
    q('UPDATE game_profiles SET has_pic = 0 WHERE user_id = ?', [$uid]);
}

// Antwort fürs Spiel
function gp_json(array $user): array
{
    $p = gp_get((int)$user['id']);
    $has = (int)$p['has_pic'] === 1 && is_file(avatar_file((int)$user['id']));
    return [
        'name' => $user['username'],
        'avatar' => (int)$p['avatar'],
        'pic' => $has ? ('/avatar.php?u=' . (int)$user['id'] . '&v=' . rawurlencode((string)$p['updated_at'])) : '',
        'banner' => $p['banner'],
        'banner_style' => (int)$p['banner_style'],
        'banner_id' => $p['banner_id'],
        'title' => $p['title'],
        'updated_at' => $p['updated_at'],
        'alpha_status' => $user['alpha_status'],
    ];
}

// ---------- Anmeldung fürs Spiel (Token statt Sitzung) ----------

function api_token_create(int $uid): string
{
    $tok = bin2hex(random_bytes(32));
    q('INSERT INTO api_tokens (user_id, token_hash, created_at, last_used) VALUES (?, ?, ?, ?)', [$uid, hash('sha256', $tok), now_utc(), now_utc()]);
    return $tok;
}

function api_user(): ?array
{
    $h = $_SERVER['HTTP_AUTHORIZATION'] ?? ($_SERVER['REDIRECT_HTTP_AUTHORIZATION'] ?? '');
    if (!preg_match('/^Bearer\s+([0-9a-f]{64})$/', $h, $m)) {
        return null;
    }
    $row = q('SELECT user_id FROM api_tokens WHERE token_hash = ?', [hash('sha256', $m[1])])->fetch();
    if (!$row) {
        return null;
    }
    q('UPDATE api_tokens SET last_used = ? WHERE token_hash = ?', [now_utc(), hash('sha256', $m[1])]);
    return q('SELECT * FROM users WHERE id = ?', [$row['user_id']])->fetch() ?: null;
}


// ---------- Feedback (Homepage und Spiel) ----------

// Prüft eine neue Rückmeldung; leer = in Ordnung
function fb_check(int $uid, string $cat, string $title, string $body): array
{
    $errors = [];
    $recent = (int)q('SELECT COUNT(*) FROM feedback WHERE user_id = ? AND created_at > ?', [$uid, gmdate('Y-m-d H:i:s', time() - 3600)])->fetchColumn();
    if (!isset(FEEDBACK_KATEGORIEN[$cat])) {
        $errors[] = 'Bitte wähle eine Kategorie.';
    }
    if (str_len($title) < 3 || str_len($title) > 120) {
        $errors[] = 'Der Titel braucht 3 bis 120 Zeichen.';
    }
    if (str_len($body) < 10 || str_len($body) > 5000) {
        $errors[] = 'Die Beschreibung braucht 10 bis 5000 Zeichen.';
    }
    if ($recent >= 10) {
        $errors[] = 'Du hast in der letzten Stunde schon 10 Rückmeldungen geschickt. Danke! Bitte versuch es etwas später wieder.';
    }
    return $errors;
}

function fb_list_json(int $uid): array
{
    $out = [];
    foreach (q('SELECT * FROM feedback WHERE user_id = ? ORDER BY created_at DESC', [$uid])->fetchAll() as $f) {
        $out[] = [
            'id' => (int)$f['id'],
            'category' => $f['category'],
            'category_name' => FEEDBACK_KATEGORIEN[$f['category']] ?? $f['category'],
            'title' => $f['title'],
            'body' => $f['body'],
            'status' => $f['status'],
            'status_name' => FEEDBACK_STATUS[$f['status']][0] ?? $f['status'],
            'reward' => $f['reward'],
            'reply' => $f['admin_reply'],
            'created_at' => $f['created_at'],
            'reward_kind' => (string)($f['reward_kind'] ?? ''),
            'reward_amount' => (int)($f['reward_amount'] ?? 0),
            'reward_item' => (string)($f['reward_item'] ?? ''),
            'reward_veh' => (string)($f['reward_veh'] ?? ''),
            'claimable' => fb_claimable($f),
            'claimed' => !empty($f['claimed_at']),
        ];
    }
    return $out;
}

// ---------- Belohnungen für Feedback (im Spiel abholen) ----------

// Liste aller vergebbaren Skins, Banner, Titel, Fahrzeuge (erzeugt von tools/reward_catalog.gd)
function reward_catalog(): array
{
    static $c = null;
    if ($c === null) {
        $c = json_decode((string)@file_get_contents(__DIR__ . '/reward_catalog.json'), true) ?: [];
        $c += ['vehicles' => [], 'skins' => [], 'banners' => [], 'titles' => []];
    }
    return $c;
}

function reward_find(string $list, string $id): ?array
{
    foreach (reward_catalog()[$list] as $it) {
        if ($it['id'] === $id) {
            return $it;
        }
    }
    return null;
}

// Prüft die Auswahl in der Verwaltung. Rückgabe: [Felder, Anzeigetext] oder Fehlertext.
// item: "banner:<id>", "title:<id>" oder "skin:<id>"; veh: Fahrzeug-ID oder "*" (alle).
function reward_build(string $kind, int $amount, string $item, string $veh): array|string
{
    if (!isset(REWARD_KINDS[$kind])) {
        return 'Unbekannte Belohnung.';
    }
    [$name, $needAmount, $max] = REWARD_KINDS[$kind];
    $f = ['reward_kind' => $kind, 'reward_amount' => 0, 'reward_item' => '', 'reward_veh' => ''];
    if ($needAmount) {
        if ($amount < 1 || $amount > $max) {
            return "Menge für $name: 1 bis $max.";
        }
        $f['reward_amount'] = $amount;
        $txt = match ($kind) {
            'cr' => number_format($amount, 0, ',', '.') . ' Credits',
            'box' => $amount . ($amount === 1 ? ' Loot-Box' : ' Loot-Boxen'),
            'xp' => number_format($amount, 0, ',', '.') . ' XP',
            'lvl' => $amount . ($amount === 1 ? ' Level-Up' : ' Level-Ups'),
        };
        return [$f, $txt];
    }
    $id = str_starts_with($item, $kind . ':') ? substr($item, strlen($kind) + 1) : '';
    $list = ['banner' => 'banners', 'title' => 'titles', 'skin' => 'skins'][$kind];
    $it = $id !== '' ? reward_find($list, $id) : null;
    if (!$it) {
        return "Bitte bei „Gegenstand“ ein passendes $name auswählen.";
    }
    $f['reward_item'] = $id;
    if ($kind === 'banner') {
        return [$f, 'Banner „' . $it['name'] . '“'];
    }
    if ($kind === 'title') {
        return [$f, 'Titel „' . $it['name'] . '“'];
    }
    if ($veh === '*') {
        $vn = 'alle Fahrzeuge';
    } else {
        $v = reward_find('vehicles', $veh);
        if (!$v) {
            return 'Bitte ein Fahrzeug für den Skin auswählen.';
        }
        $vn = $v['name'];
    }
    $f['reward_veh'] = $veh;
    return [$f, $it['kind'] . ' „' . $it['name'] . '“ für ' . $vn];
}

function fb_claimable(array $f): bool
{
    return $f['status'] === 'belohnt' && (string)($f['reward_kind'] ?? '') !== '' && empty($f['claimed_at']);
}

// Anzahl offener (abholbarer) Belohnungen eines Fahrers
function fb_open_rewards(int $uid): int
{
    return (int)q("SELECT COUNT(*) FROM feedback WHERE user_id = ? AND status = 'belohnt' AND reward_kind <> '' AND claimed_at IS NULL", [$uid])->fetchColumn();
}

// Belohnung abholen: genau einmal (auch bei mehreren PCs). Rückgabe: Belohnung oder Fehlertext.
function fb_claim(int $uid, int $id): array|string
{
    $f = q('SELECT * FROM feedback WHERE id = ? AND user_id = ?', [$id, $uid])->fetch();
    if (!$f || !fb_claimable($f)) {
        return 'Diese Belohnung ist nicht (mehr) abholbar.';
    }
    $n = q("UPDATE feedback SET claimed_at = ? WHERE id = ? AND user_id = ? AND status = 'belohnt' AND claimed_at IS NULL", [now_utc(), $id, $uid])->rowCount();
    if ($n !== 1) {
        return 'Diese Belohnung wurde schon abgeholt.';
    }
    return ['id' => (int)$f['id'], 'kind' => $f['reward_kind'], 'amount' => (int)$f['reward_amount'],
        'item' => $f['reward_item'], 'veh' => $f['reward_veh'], 'text' => $f['reward']];
}
