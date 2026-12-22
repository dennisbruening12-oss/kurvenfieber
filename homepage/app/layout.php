<?php
declare(strict_types=1);

function discord_url(): string
{
    return (string)cfg('discord_url', 'https://discord.gg/pj3VPcMCsT');
}

function page_head(string $title, string $bodyClass = ''): void
{
    $u = current_user();
    $full = $title === '' ? 'Kurvenfieber – Closed Alpha ab 23.12.' : $title . ' – Kurvenfieber';
    ?>
<!DOCTYPE html>
<html lang="de">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title><?= e($full) ?></title>
<meta name="description" content="Kurvenfieber: das Kart-Rennspiel für PC mit Sprit, Schaden, Boxenstopps und Gadgets. Jetzt für die Closed Alpha ab 23.12. registrieren.">
<meta property="og:title" content="Kurvenfieber – Closed Alpha ab 23.12.">
<meta property="og:description" content="Kart-Rennen mit Sprit, Schaden und Boxenstopps. Jetzt für die Closed Alpha registrieren.">
<meta property="og:image" content="<?= e(rtrim((string)cfg('base_url'), '/')) ?>/assets/img/og.jpg">
<meta property="og:type" content="website">
<meta name="theme-color" content="#0b0d14">
<link rel="icon" type="image/png" href="/assets/img/favicon.png">
<link rel="apple-touch-icon" href="/assets/img/icon_256.png">
<link rel="stylesheet" href="/assets/css/style.css?v=4">
<script src="/assets/js/site.js?v=4" defer></script>
</head>
<body class="<?= e($bodyClass) ?>">
<header class="topbar">
  <a class="brand" href="/"><img src="/assets/img/logo.png" alt="Kurvenfieber" width="180" height="52"></a>
  <a class="live-badge" href="#" target="_blank" rel="noopener" hidden data-live-link><span class="live-dot"></span>LIVE auf Twitch</a>
  <button class="menu-toggle" type="button" aria-label="Menü" aria-expanded="false">☰</button>
  <nav class="nav">
    <a href="/#spiel">Das Spiel</a>
    <a href="/#strecken">Strecken</a>
    <a href="/#alpha">Closed Alpha</a>
    <a href="/#faq">FAQ</a>
    <?php if (discord_url() !== ''): ?><a href="<?= e(discord_url()) ?>" target="_blank" rel="noopener">Discord</a><?php endif; ?>
    <?php if ($u): ?>
      <?php if ($u['role'] === 'admin'): ?><a href="/admin.php">Verwaltung</a><?php endif; ?>
      <a class="btn btn-small" href="/konto.php"><?= e($u['username']) ?></a>
      <form method="post" action="/logout.php" class="inline"><?= csrf_field() ?><button class="linklike" type="submit">Abmelden</button></form>
    <?php else: ?>
      <a href="/login.php">Anmelden</a>
      <a class="btn btn-small" href="/registrieren.php">Jetzt registrieren</a>
    <?php endif; ?>
  </nav>
</header>
<?php foreach (take_flashes() as [$type, $msg]): ?>
  <div class="flash flash-<?= e($type) ?>"><?= e($msg) ?></div>
<?php endforeach; ?>
<a class="plan-banner" href="#" target="_blank" rel="noopener" hidden data-plan-link><span class="plan-icon">📺</span><span><strong data-plan-head></strong> <span data-plan-info></span></span> <span class="plan-cta">Kanal ansehen →</span></a>
<a class="live-banner" href="#" target="_blank" rel="noopener" hidden data-live-link><span class="live-dot"></span><strong>Wir sind gerade live auf Twitch!</strong> <span>Jetzt zuschauen →</span></a>
<main>
<?php
}

function page_foot(): void
{
    ?>
</main>
<footer class="footer">
  <div class="footer-inner">
    <img src="/assets/img/icon_256.png" alt="" width="48" height="48">
    <p>© <?= date('Y') ?> Kurvenfieber. Ein Indie-Rennspiel in Entwicklung.</p>
    <nav><?php if (discord_url() !== ''): ?><a href="<?= e(discord_url()) ?>" target="_blank" rel="noopener">Discord</a> · <?php endif; ?><a href="/impressum.php">Impressum</a> · <a href="/datenschutz.php">Datenschutz</a></nav>
  </div>
</footer>
</body>
</html>
<?php
}
