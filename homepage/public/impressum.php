<?php
declare(strict_types=1);
require __DIR__ . '/../app/bootstrap.php';
require __DIR__ . '/../app/layout.php';
$i = cfg('impressum', []);
page_head('Impressum');
?>
<section class="section">
  <div class="wrap narrow card text-page">
    <h1>Impressum</h1>
    <h2>Angaben gemäß § 5 DDG</h2>
    <p><?= e($i['name'] ?? '') ?><br><?= e($i['strasse'] ?? '') ?><br><?= e($i['ort'] ?? '') ?></p>
    <h2>Kontakt</h2>
    <p>E-Mail: <?= e($i['email'] ?? '') ?></p>
    <h2>Verantwortlich für den Inhalt</h2>
    <p><?= e($i['name'] ?? '') ?>, Anschrift wie oben.</p>
  </div>
</section>
<?php page_foot();
