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
    <p>Wenn du ein Konto anlegst, speichern wir deinen Fahrernamen, deine E-Mail-Adresse, dein Passwort (nur verschlüsselt als Hash, nie im Klartext), womit du spielst, freiwillig deinen Discord-Namen und deinen Text zur Bewerbung. Dazu den Status deiner Anmeldung, dein Feedback, Zeitpunkte von Registrierung und Anmeldung, wie oft du das Spiel heruntergeladen hast und wann zum ersten Mal.</p>
    <p>Zweck: Durchführung der Closed Alpha (Auswahl der Tester, Download, Feedback und Belohnungen im Spiel). Rechtsgrundlage ist Art. 6 Abs. 1 lit. b DSGVO (Teilnahme an der Testphase) und deine Einwilligung nach Art. 6 Abs. 1 lit. a DSGVO.</p>

    <p><strong>Beim Spielen:</strong> Das Spiel ist mit deinem Konto verbunden und überträgt dein Spielprofil (Name, Bild, Banner, Titel), deine Spielzeit und deine Rennstatistik (zum Beispiel Rennen, Platzierungen, Strecken, Fahrzeuge). Solange es läuft, meldet es alle paar Sekunden, dass du online bist und ob du im Menü oder im Rennen bist. Gespeichert werden davon nur der letzte Zeitpunkt und der letzte Zustand, kein Verlauf. Dazu kommen deine Freundesliste, offene Anfragen und Spieler, die du meidest.</p>
    <p>Deine Freunde und Party-Mitglieder sehen, ob du online bist, deine Freunde auch, wann du zuletzt online warst. Spielzeit, Statistik, Downloads und Online-Status sieht außerdem der Betreiber in der Verwaltung.</p>
    <p>Zweck: Online-Funktionen (Freunde, Party, Mitspielersuche; Art. 6 Abs. 1 lit. b DSGVO) und Auswertung der Testphase, also ob und wie viel getestet wird (berechtigtes Interesse, Art. 6 Abs. 1 lit. f DSGVO).</p>

    <h2>3. Server-Protokolle und Schutz vor Missbrauch</h2>
    <p>Der Webserver protokolliert technisch notwendige Daten (IP-Adresse, Zeitpunkt, aufgerufene Seite, Browser) zur Sicherheit des Betriebs. Fehlgeschlagene Anmeldungen und Registrierungen speichern wir mit IP-Adresse höchstens 24 Stunden, um Passwort-Raten und Spam zu verhindern (Art. 6 Abs. 1 lit. f DSGVO). Die Spielserver protokollieren, welcher Fahrername wann einem Online-Raum beitritt, um Fehler zu finden.</p>

    <h2>4. Cookies</h2>
    <p>Wir setzen nur ein technisch notwendiges Sitzungs-Cookie, damit du angemeldet bleibst. Es gibt keine Tracking- oder Werbe-Cookies und keine eingebundenen Dienste von Dritten (keine externen Schriften, kein Analytics).</p>
    <p>Auf der Seite verlinken wir unseren Discord-Server. Das ist nur ein Link: Erst wenn du ihn anklickst, verlässt du diese Seite, und es gelten die Datenschutzbestimmungen von Discord.</p>

    <h2>5. Hosting</h2>
    <p>Die Seite läuft auf einem Server der Hetzner Online GmbH in Deutschland. Mit Hetzner besteht ein Vertrag zur Auftragsverarbeitung.</p>

    <h2>6. Speicherdauer</h2>
    <p>Deine Kontodaten speichern wir, bis du dein Konto löschst. Das kannst du jederzeit selbst in deinem Konto tun; dabei werden auch dein Feedback, deine Anmeldung, dein Spielprofil, deine Statistik und dein Online-Status gelöscht.</p>

    <h2>7. Deine Rechte</h2>
    <p>Du hast das Recht auf Auskunft, Berichtigung, Löschung, Einschränkung der Verarbeitung, Datenübertragbarkeit und Widerspruch sowie das Recht, eine Einwilligung jederzeit zu widerrufen. Außerdem kannst du dich bei einer Datenschutz-Aufsichtsbehörde beschweren. Schreib uns dazu einfach an die oben genannte E-Mail-Adresse.</p>
  </div>
</section>
<?php page_foot();
