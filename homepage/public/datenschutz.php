<?php
declare(strict_types=1);
require __DIR__ . '/../app/bootstrap.php';
require __DIR__ . '/../app/layout.php';
$i = cfg('impressum', []);
page_head('Datenschutz');
?>
<section class="section">
  <div class="wrap narrow card text-page">
    <h1>Datenschutzerklärung</h1>
    <h2>1. Verantwortlicher</h2>
    <p><?= e($i['name'] ?? '') ?>, <?= e($i['strasse'] ?? '') ?>, <?= e($i['ort'] ?? '') ?>, E-Mail: <?= e($i['email'] ?? '') ?></p>

    <h2>2. Welche Daten wir speichern</h2>
    <p>Wenn du ein Konto anlegst, speichern wir deinen Fahrernamen, deine E-Mail-Adresse, dein Passwort (nur verschlüsselt als Hash, nie im Klartext), womit du spielst, freiwillig deinen Discord-Namen und deinen Text zur Bewerbung. Dazu den Status deiner Anmeldung, dein Feedback, Zeitpunkte von Registrierung und Anmeldung und wie oft du das Spiel heruntergeladen hast.</p>
    <p>Zweck: Durchführung der Closed Alpha (Auswahl der Tester, Download, Feedback und Belohnungen im Spiel). Rechtsgrundlage ist Art. 6 Abs. 1 lit. b DSGVO (Teilnahme an der Testphase) und deine Einwilligung nach Art. 6 Abs. 1 lit. a DSGVO.</p>

    <h2>3. Server-Protokolle und Schutz vor Missbrauch</h2>
    <p>Der Webserver protokolliert technisch notwendige Daten (IP-Adresse, Zeitpunkt, aufgerufene Seite, Browser) zur Sicherheit des Betriebs. Fehlgeschlagene Anmeldungen und Registrierungen speichern wir mit IP-Adresse höchstens 24 Stunden, um Passwort-Raten und Spam zu verhindern (Art. 6 Abs. 1 lit. f DSGVO).</p>

    <h2>4. Cookies</h2>
    <p>Wir setzen nur ein technisch notwendiges Sitzungs-Cookie, damit du angemeldet bleibst. Es gibt keine Tracking- oder Werbe-Cookies und keine eingebundenen Dienste von Dritten (keine externen Schriften, kein Analytics).</p>
    <p>Auf der Seite verlinken wir unseren Discord-Server. Das ist nur ein Link: Erst wenn du ihn anklickst, verlässt du diese Seite, und es gelten die Datenschutzbestimmungen von Discord.</p>

    <h2>5. Hosting</h2>
    <p>Die Seite läuft auf einem Server der Hetzner Online GmbH in Deutschland. Mit Hetzner besteht ein Vertrag zur Auftragsverarbeitung.</p>

    <h2>6. Speicherdauer</h2>
    <p>Deine Kontodaten speichern wir, bis du dein Konto löschst. Das kannst du jederzeit selbst in deinem Konto tun; dabei werden auch dein Feedback und deine Anmeldung gelöscht.</p>

    <h2>7. Deine Rechte</h2>
    <p>Du hast das Recht auf Auskunft, Berichtigung, Löschung, Einschränkung der Verarbeitung, Datenübertragbarkeit und Widerspruch sowie das Recht, eine Einwilligung jederzeit zu widerrufen. Außerdem kannst du dich bei einer Datenschutz-Aufsichtsbehörde beschweren. Schreib uns dazu einfach an die oben genannte E-Mail-Adresse.</p>
  </div>
</section>
<?php page_foot();
