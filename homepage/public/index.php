<?php
declare(strict_types=1);
require __DIR__ . '/../app/bootstrap.php';
require __DIR__ . '/../app/layout.php';

$u = current_user();
$released = is_released();
$rel = release_ts();
$left = max(0, $rel - time());
// Hinweis auf die Test-Rennturniere bis zum Ende des zweiten Turniers zeigen
$turnierEnde = (new DateTimeImmutable('2026-12-27 22:00', new DateTimeZone('Europe/Berlin')))->getTimestamp();

$strecken = [
    ['bergdorf', 'Bergdorf', 'Bergland-Cup', 'Enge Gassen, Bahnübergang und ein Zug, der nicht wartet.'],
    ['waldpass', 'Waldpass & Stausee', 'Bergland-Cup', 'Schotter-Abkürzung durch den Wald, knapp schneller, viel riskanter.'],
    ['felsenschlucht', 'Felsenschlucht', 'Bergland-Cup', 'Tunnel mit Steigung, dann schießt dich die Kanone über die Schlucht.'],
    ['kueste', 'Küstenstraße', 'Küsten-Cup', 'Sand, Wellen am Strand und Abschnitte unter Wasser.'],
    ['hafen', 'Hafen', 'Küsten-Cup', 'Container, Kran und Güterzug mitten im Rennen.'],
    ['autobahn', 'Autobahnkreuz', 'Küsten-Cup', 'Rampen, Baustellen-Schranke und Vollgas über mehrere Ebenen.'],
    ['altstadt', 'Altstadt', 'Städte-Cup', 'Pflaster, Straßenbahn und Kurven, die keine Fehler verzeihen.'],
    ['innenstadt', 'Innenstadt bei Nacht', 'Städte-Cup', 'Neon, Parkhausdach und ein Bus im Gegenverkehr.'],
    ['gipfelsturm', 'Gipfelsturm', 'Städte-Cup', 'Passstraße, Bergsee mit Unterwasserfahrt und langer Kurventunnel.'],
    ['hauptstadt', 'Hauptstadt-Finale', 'Finale', 'Arkaden, Hinterhöfe, Looping: das große Finale der Tour.'],
];

page_head('', 'home');
?>
<section class="hero">
  <div class="hero-bg" aria-hidden="true"></div>
  <div class="hero-inner">
    <img class="hero-logo" src="/assets/img/logo.png" alt="Kurvenfieber" width="1000" height="291">
    <p class="hero-claim">Sprit. Schaden. Boxenstopp. <span>Wer zu spät tankt, verliert.</span></p>

    <?php if (!$released): ?>
      <p class="hero-kicker">Closed Alpha startet am <strong>23. Dezember 2026 um 17:00 Uhr</strong></p>
      <div class="countdown" data-target="<?= $rel * 1000 ?>" role="timer" aria-live="off">
        <div><span data-unit="d"><?= intdiv($left, 86400) ?></span><small>Tage</small></div>
        <div><span data-unit="h"><?= str_pad((string)intdiv($left % 86400, 3600), 2, '0', STR_PAD_LEFT) ?></span><small>Stunden</small></div>
        <div><span data-unit="m"><?= str_pad((string)intdiv($left % 3600, 60), 2, '0', STR_PAD_LEFT) ?></span><small>Minuten</small></div>
        <div><span data-unit="s"><?= str_pad((string)($left % 60), 2, '0', STR_PAD_LEFT) ?></span><small>Sekunden</small></div>
      </div>
    <?php else: ?>
      <p class="hero-kicker live">Die Closed Alpha läuft!</p>
    <?php endif; ?>

    <?php if (time() < $turnierEnde): ?>
      <div class="event-box">
        <div class="event-icon" aria-hidden="true">🏆</div>
        <div>
          <strong>Erste Rennturniere: Sonntag, 27.12., 18 und 20 Uhr</strong>
          <p>Zwei Test-Turniere in der Closed Alpha. Anmeldung im Spiel 15 Minuten vorher, 10 Fahrer, K.-o.-Runden bis zum Finale in der Hauptstadt. Der Sieger bekommt einen exklusiven Skin und die Discord-Rolle „Turniersieger“.</p>
        </div>
      </div>
    <?php endif; ?>

    <div class="hero-cta">
      <?php if (!$u): ?>
        <a class="btn btn-big" href="/registrieren.php">Für die Closed Alpha registrieren</a>
        <a class="btn btn-ghost" href="/login.php">Ich habe schon ein Konto</a>
      <?php elseif ($released && $u['alpha_status'] === 'bestaetigt'): ?>
        <a class="btn btn-big" href="/download.php">Jetzt herunterladen</a>
        <a class="btn btn-ghost" href="/konto.php#feedback">Feedback geben</a>
      <?php else: ?>
        <a class="btn btn-big" href="/konto.php">Status meiner Anmeldung: <?= e(ALPHA_STATUS[$u['alpha_status']][0] ?? '') ?></a>
      <?php endif; ?>
    </div>
    <p class="hero-note">Kostenlos · PC (Windows) · Controller empfohlen · Plätze begrenzt</p>
    <?php if (discord_url() !== ''): ?>
      <p class="hero-note"><a class="btn btn-ghost btn-small" href="<?= e(discord_url()) ?>" target="_blank" rel="noopener">Unserem Discord beitreten</a></p>
    <?php endif; ?>
  </div>
  <a class="scroll-hint" href="#spiel" aria-label="Weiter nach unten">⌄</a>
</section>

<section id="spiel" class="section">
  <div class="wrap">
    <h2 class="section-title">Kart-Rennen, aber <span class="hot">mit Taktik</span></h2>
    <p class="lead">Kurvenfieber ist ein schnelles Kart-Rennspiel für PC. Kurze Strecken, viele Runden, volles Feld mit bis zu 8 Fahrern. Und mittendrin die Frage: Wann fährst du in die Box?</p>
    <div class="features">
      <article class="feature">
        <div class="f-icon">⛽</div>
        <h3>Sprit & Schaden</h3>
        <p>Der Tank reicht nicht fürs ganze Rennen. Treffer und Rempler kosten Tempo, ab einem gewissen Schaden raucht dein Kart.</p>
      </article>
      <article class="feature">
        <div class="f-icon">🔧</div>
        <h3>Boxenstopp mit Boost</h3>
        <p>Kurz anhalten, tanken und reparieren in einem Rutsch, beim Rausfahren gibt's einen Boost. In der letzten Runde bleibt die Box zu.</p>
      </article>
      <article class="feature">
        <div class="f-icon">🎁</div>
        <h3>Überraschungsboxen</h3>
        <p>Funkenrakete, Ölfleck, Haftmine, Schockwelle, Turbo oder Schild. Wer hinten liegt, bekommt eher etwas zum Aufholen.</p>
      </article>
      <article class="feature">
        <div class="f-icon">🏁</div>
        <h3>10 Strecken, 4 Cups</h3>
        <p>Vom Bergdorf über Hafen und Autobahnkreuz bis zum Hauptstadt-Finale. Mit Story-Modus "Tour durch Velaria".</p>
      </article>
      <article class="feature">
        <div class="f-icon">🌀</div>
        <h3>Drift & Windschatten</h3>
        <p>Drift aufladen, bis die Funken orange werden, dann Mini-Turbo. Dicht hinter dem Gegner gibt's Windschatten.</p>
      </article>
      <article class="feature">
        <div class="f-icon">🎮</div>
        <h3>Mit Freunden</h3>
        <p>Online mit Freunden auf unserem Server oder lokal im Splitscreen. Komplett mit Controller spielbar.</p>
      </article>
    </div>
  </div>
</section>

<section id="strecken" class="section section-dark">
  <div class="wrap">
    <h2 class="section-title">Die Tour durch <span class="cool">Velaria</span></h2>
    <p class="lead">Nicht überall Asphalt: Pflaster, Schotter, Sand und Feldweg fahren sich jeweils anders. Dazu Züge, Kräne, Wellen und Gegenverkehr.</p>
    <div class="tracks">
      <?php foreach ($strecken as [$id, $name, $cup, $text]): ?>
        <?php $fin = $id === 'hauptstadt'; ?>
        <figure class="track<?= $fin ? ' track-finale' : '' ?>">
          <img src="/assets/img/strecke_<?= e($id) ?><?= $fin ? '_breit' : '' ?>.jpg" alt="Strecke <?= e($name) ?>" width="800" height="356" loading="lazy">
          <figcaption><span class="cup"><?= e($cup) ?></span><strong><?= e($name) ?></strong><span><?= e($text) ?></span></figcaption>
        </figure>
      <?php endforeach; ?>
    </div>
    <p class="small muted center">Bilder aus der aktuellen Entwicklungsversion. Grafik wird laufend verbessert.</p>
  </div>
</section>

<section id="alpha" class="section">
  <div class="wrap">
    <h2 class="section-title">Closed Alpha: <span class="hot">so bist du dabei</span></h2>
    <ol class="steps">
      <li><span>1</span><h3>Konto anlegen</h3><p>Registriere dich mit Fahrername und E-Mail. Dein Konto ist gleichzeitig deine Bewerbung.</p></li>
      <li><span>2</span><h3>Bestätigung abwarten</h3><p>Wir schalten Tester nach und nach frei. Den Status siehst du jederzeit in deinem Konto.</p></li>
      <li><span>3</span><h3>Ab 23.12. herunterladen</h3><p>Am 23. Dezember um 17 Uhr erscheint in deinem Konto der Download-Knopf.</p></li>
      <li><span>4</span><h3>Feedback geben, Belohnung holen</h3><p>Melde Bugs und Ideen direkt hier. Für freigegebenes Feedback gibt es eine Belohnung im Spiel.</p></li>
    </ol>
    <div class="note-box">
      <strong>Was in der Closed Alpha drin ist:</strong> Story-Modus, Einzelrennen, Cups, Zeitrennen, Splitscreen, Online mit Freunden
      (Party bis 4) und Casual online mit allen Modi: Einzelrennen, Gesamtrennen, Chaos und Cup.
      <strong>Ranked bleibt in der Alpha geschlossen.</strong>
    </div>
    <div class="note-box">
      <strong>Testturniere am Sonntag, 27. Dezember, um 18 und 20 Uhr:</strong> 10 Fahrer, fünf K.-o.-Runden mit Quali und Rennen,
      Finale in der Hauptstadt. Anmeldung 15 Minuten vorher im Spiel (Online &gt; Testturniere).
      Der Sieger bekommt einen exklusiven, bewegten Gold-Skin für alle Fahrzeuge und den Titel „Testturnier-Sieger“.
    </div>
    <?php if (discord_url() !== ''): ?>
      <p class="center">Fragen, Mitspieler suchen, Clips teilen: Komm auf unseren <a href="<?= e(discord_url()) ?>" target="_blank" rel="noopener">Discord-Server</a>.</p>
    <?php endif; ?>
    <div class="center">
      <?php if (!$u): ?>
        <a class="btn btn-big" href="/registrieren.php">Jetzt registrieren</a>
      <?php else: ?>
        <a class="btn btn-big" href="/konto.php">Zu meinem Konto</a>
      <?php endif; ?>
    </div>
  </div>
</section>

<section id="faq" class="section section-dark">
  <div class="wrap narrow">
    <h2 class="section-title">Häufige Fragen</h2>
    <details><summary>Was kostet die Closed Alpha?</summary><p>Nichts. Die Alpha ist kostenlos, du brauchst nur ein Konto und eine Freischaltung.</p></details>
    <details><summary>Welche Hardware brauche ich?</summary><p>Einen Windows-PC mit aktueller Grafikkarte. Ein Controller (PlayStation oder Xbox) wird empfohlen, Tastatur geht auch.</p></details>
    <details><summary>Wann werde ich freigeschaltet?</summary><p>Wir prüfen die Anmeldungen von Hand und schalten nach und nach frei. Den aktuellen Stand siehst du immer in deinem Konto.</p></details>
    <details><summary>Darf ich Videos und Screenshots machen?</summary><p>Ja, gern. Bitte beachte nur, dass es eine frühe Version ist und noch Fehler enthält.</p></details>
    <details><summary>Was für Belohnungen gibt es für Feedback?</summary><p>Für hilfreiches Feedback gibt es nach Freigabe eine Belohnung im Spiel, zum Beispiel einen exklusiven Skin. Welche genau, steht dann in deinem Konto.</p></details>
    <?php if (discord_url() !== ''): ?><details><summary>Gibt es eine Community?</summary><p>Ja, auf unserem <a href="<?= e(discord_url()) ?>" target="_blank" rel="noopener">Discord-Server</a>. Dort gibt es Neuigkeiten zuerst, du findest Mitspieler und kannst Bugs melden.</p></details><?php endif; ?>
    <details><summary>Wie spiele ich mit Freunden?</summary><p>Deine Freunde registrieren sich hier und werden freigeschaltet. Im Spiel unter Online lädst du sie per Fahrername in deine Party ein (bis zu 4) und ihr fahrt zusammen Casual.</p></details>
    <details><summary>Kommt Kurvenfieber auf Steam?</summary><p>Das ist der Plan. Die Closed Alpha ist der erste Schritt dahin.</p></details>
  </div>
</section>
<?php page_foot();
