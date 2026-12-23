# Kurvenfieber-Homepage (Closed Alpha)

Ankündigungsseite mit Countdown bis **23.12.2026, 17:00 Uhr**, Registrierung (Konto = Bewerbung für die Closed Alpha),
Login, Statusanzeige, Feedback mit Belohnungen und eine Verwaltung für dich.
Technik: einfaches PHP + MariaDB, keine Fremddienste, keine Tracking-Cookies, keine externen Schriften.

## Was die Seite kann

| Bereich | Inhalt |
|---|---|
| Startseite `/` | Logo, Countdown, 6 Spiel-Merkmale, 10 Strecken, „So bist du dabei“, FAQ. Ab 23.12., 17 Uhr statt Countdown „Die Closed Alpha läuft!“ |
| `/registrieren.php` | Fahrername, E-Mail, Passwort, Controller, Discord (freiwillig), „Warum willst du testen?“ (freiwillig), Datenschutz-Haken. Danach automatisch angemeldet, Status „In Prüfung“ |
| `/login.php` | Anmelden mit E-Mail oder Fahrername. Nach 8 Fehlversuchen 15 Minuten Sperre pro IP |
| `/konto.php` | Status der Anmeldung (In Prüfung / Bestätigt / Abgelehnt) mit deiner Nachricht, Download-Knopf (nur bestätigt + ab Start), Feedback senden, eigene Rückmeldungen mit Status, Belohnungen, Profil, Passwort ändern, Konto löschen |
| Spielprofil (auf `/konto.php`) | Fahrername, Profilbild (PNG/JPG/WEBP, max. 2 MB), Banner und Titel. Gilt im Spiel genauso: dort unter Einstellungen > Konto mit demselben Konto anmelden. Banner/Titel, die im Spiel freigeschaltet sind, stehen hier zur Auswahl |
| `/api.php` | Schnittstelle fürs Spiel (Anmelden mit Token, Profil holen/speichern, Profilbild). Bilder liegen in `storage/avatars/` |
| `/admin.php` | Nur für dich: Zahlen, Anfragen bestätigen/ablehnen (einzeln mit Nachricht oder mehrere markiert), Passwort eines Nutzers zurücksetzen, Feedback freigeben mit Belohnungstext oder ablehnen, Tester-Liste als CSV |
| `/download.php` | Liefert die Spieldatei nur an bestätigte Tester ab Startzeit. Du als Admin kannst schon vorher testen |
| Impressum / Datenschutz | Vorlagen, Angaben kommen aus `config.php` |

Ranked wird auf der Seite als „in der Alpha geschlossen“ genannt.

## Einrichten auf dem Hetzner-Server (einmalig)

Alle Befehle in Putty als **root**.

**0. Domain:** Beim Domain-Anbieter für `kurvenfieber.io` zwei **A-Records** anlegen: `@` und `www` → `46.224.24.254`.
Kann bis zu einer Stunde dauern, bis das wirkt. Prüfen: `getent hosts kurvenfieber.io` zeigt die IP.

**1. Neuesten Stand holen** (das Spiel-Repository liegt schon für den Spieleserver auf dem Server):
```bash
sudo -u kurvenfieber git -C /opt/kurvenfieber/spiel pull
```
> Gibt es `/opt/kurvenfieber/spiel` noch nicht, zuerst `server/ANLEITUNG_SERVER.md` Schritt 1 und 2 machen.

**2. Seite einrichten** (Pakete, Dateien nach `/var/www/kurvenfieber`, Datenbank, Nginx, HTTPS-Zertifikat):
```bash
bash /opt/kurvenfieber/spiel/homepage/server/install_homepage.sh kurvenfieber.eu
```
Die WordPress-Seiten werden dabei nicht verändert. Das Datenbank-Passwort wird zufällig erzeugt und steht nur in `config.php`.

**3. Impressum eintragen** (Pflicht in Deutschland):
```bash
nano /var/www/kurvenfieber/config.php
```
Unten bei `'impressum'` Name, Straße, Ort und E-Mail eintragen. Speichern: Strg+O, Enter, Strg+X.

**4. Dein Admin-Konto anlegen** (Passwort wird abgefragt, mind. 10 Zeichen):
```bash
KF_CONFIG=/var/www/kurvenfieber/config.php php /var/www/kurvenfieber/tools/setup.php admin Dennis DEINE@EMAIL
```
Danach auf der Seite anmelden, oben erscheint „Verwaltung“.

**5. Spieldatei hochladen** (sobald der Windows-Build fertig ist), z. B. mit WinSCP nach
`/var/www/kurvenfieber/storage/downloads/Kurvenfieber_ClosedAlpha.zip`, dann:
```bash
chown root:www-data /var/www/kurvenfieber/storage/downloads/*.zip && chmod 640 /var/www/kurvenfieber/storage/downloads/*.zip
```
Als Admin kannst du den Download in deinem Konto sofort testen.

## Aktualisieren (nach Änderungen an der Seite)

```bash
sudo -u kurvenfieber git -C /opt/kurvenfieber/spiel pull
bash /opt/kurvenfieber/spiel/homepage/server/install_homepage.sh kurvenfieber.eu
```
Nur die Homepage, während auf dem Server Rennen laufen (die Spieldateien der Raum-Server bleiben unberührt):

```bash
cd /opt/kurvenfieber/spiel && sudo -u kurvenfieber git fetch -q origin main && rm -rf /tmp/kf_web && mkdir /tmp/kf_web && sudo -u kurvenfieber git archive origin/main homepage | tar -x -C /tmp/kf_web && bash /tmp/kf_web/homepage/server/install_homepage.sh kurvenfieber.eu
```
`config.php`, Datenbank und Spieldatei bleiben dabei erhalten. Das Skript legt neue Tabellen an (z. B. Spielprofil, 19.12.), installiert fehlende PHP-Module (php-gd fürs Profilbild) und startet PHP neu.

## Alltag

| Was | Wie |
|---|---|
| Anfragen bestätigen | Seite → Verwaltung → Anfragen „Offen“ |
| Anmeldungen automatisch bestätigen | Verwaltung → „Auto-Modus für Anmeldungen“ → Dauer wählen → „Einschalten“. Abgelehnte bleiben abgelehnt |
| Sehen, wer geladen hat, wie lange gespielt wurde und wer online ist | Verwaltung → „Spieler“ (Alle / Online / Geladen, nie gestartet) |
| Feedback belohnen | Verwaltung → Feedback „Offen“ → Belohnung eintragen → „Freigeben + belohnen“ |
| Nutzer hat Passwort vergessen | Verwaltung → beim Nutzer „Passwort zurücksetzen“ → angezeigtes Passwort schicken |
| Eigenes Passwort vergessen | `KF_CONFIG=/var/www/kurvenfieber/config.php php /var/www/kurvenfieber/tools/setup.php passwort Dennis` |
| Registrierung schließen | in `config.php` `'registration_open' => false` |
| Startzeit ändern | in `config.php` `'release_at'` (deutsche Zeit) |
| Datenbank sichern | `mysqldump kurvenfieber_web > /root/kf_web_$(date +%F).sql` |

## Sicherheit

- Nur `public/` ist im Web erreichbar. `config.php`, Programmcode und Spieldatei liegen außerhalb und gehören root, der Webserver darf nur lesen.
- Passwörter nur als Hash (bcrypt), Schutz gegen gefälschte Formulare (CSRF), sichere Cookies (HttpOnly, Secure, SameSite), strenge Content-Security-Policy, keine Datei-Uploads.
- Login/Registrierung doppelt gebremst (Nginx + PHP), Spam-Falle im Formular.
- Datenbank-Benutzer hat nur Rechte auf die eigene Datenbank.

## Lokal testen (Entwicklung)

```bash
cp config.example.php config.php   # db_dsn auf sqlite stellen, secure_cookies => false, download_x_accel => false
php tools/setup.php tabellen
KF_PASS=geheim12345 php tools/setup.php admin Dennis admin@example.test
php -S 127.0.0.1:8099 -t public
```

## Feedback-Belohnungen

In der Verwaltung › Feedback wählst du je Rückmeldung eine Belohnung (Credits, Loot-Boxen, XP, Level-Up, Banner, Titel oder Skin für ein Fahrzeug/alle) und schreibst einen Kommentar. „Freigeben + belohnen“ legt sie für den Fahrer bereit; er holt sie im Spiel unter Feedback ab (genau einmal). Danach steht in der Verwaltung „abgeholt am …“.
Neue Skins/Banner/Titel im Spiel: `godot --headless --path . --script res://tools/reward_catalog.gd` schreibt `app/reward_catalog.json` neu.

## Noch offen / später

- E-Mail-Benachrichtigung bei Bestätigung und „Passwort vergessen“ per Mail (braucht einen Mail-Versand, z. B. über den Domain-Anbieter).
- Bilder der Strecken sind Ladebildschirme aus dem Spiel, später durch echte Screenshots/Trailer ersetzen.
