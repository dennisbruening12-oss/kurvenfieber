# Setup + Launcher mit Auto-Update

## Was die Spieler bekommen
- Auf kurvenfieber.eu (Konto-Seite) gibt es **Kurvenfieber_Setup.exe**.
- Beim ersten Start installiert sie sich ohne Adminrechte nach `%LOCALAPPDATA%\Programs\Kurvenfieber`
  (Ordner wählbar), legt Verknüpfungen auf dem Desktop und im Startmenü an und trägt sich unter
  Windows „Apps“ zum Deinstallieren ein.
- Danach ist dieselbe exe der **Launcher**: Anmeldung mit dem Kurvenfieber-Konto (gilt auch im Spiel),
  Update-Prüfung, lädt nur geänderte Dateien, aktualisiert sich bei Bedarf selbst, dann **SPIELEN**.
- Zahnrad oben rechts: Dateien prüfen und reparieren, Ordner öffnen, Abmelden, Deinstallieren.
- Windows zeigt beim ersten Start „Der Computer wurde durch Windows geschützt“ (keine Code-Signatur):
  „Weitere Informationen“ → „Trotzdem ausführen“.

## Wer darf laden?
- Admin immer.
- Bestätigte Tester ab `release_at` in der config.php (23.12.2026, 17:00).
- Bestätigte Tester mit **Vorab-Zugang** sofort. Den Haken setzt du im Admin-Bereich
  (pro Zeile „Vorab-Zugang geben“ oder mehrere markieren → „Markierten Vorab-Zugang geben“;
  wer Vorab-Zugang bekommt, wird dabei auch bestätigt).
- Das gilt für die Setup-exe und für jede Datei, die der Launcher lädt.
  Wer noch nicht darf, sieht im Launcher einen Countdown bis zur Freigabe.

## Ein Update veröffentlichen
Wie bisher auf dem Server (als root):

    bash /opt/kurvenfieber/spiel/server/update.sh

Am Ende baut `update.sh` jetzt automatisch die Windows-Version (`server/client/client_build.sh`,
ca. 1–3 Minuten) und legt sie nach `/var/www/kurvenfieber/storage/downloads/`.
Spieler bekommen das Update beim nächsten Start des Launchers.

- Text „Neu in dieser Version“ im Launcher: `server/client/neuigkeiten.txt`.
- Nur den Spieleserver aktualisieren, ohne Windows-Version: `KF_NO_CLIENT=1 bash .../update.sh`
- Nur die Windows-Version bauen: `bash /opt/kurvenfieber/spiel/server/client/client_build.sh`
- Beim allerersten Mal lädt das Skript einmalig die Godot-Exportvorlagen (ca. 1,3 GB, danach gelöscht,
  übrig bleiben ca. 105 MB in `/opt/kurvenfieber/templates/`). Dafür müssen 2 GB frei sein.
- Platzbedarf auf dem Server: ca. 0,7–1,4 GB in `storage/downloads` (aktuelle + vorige Version).

## Technik (kurz)
- `launcher/` ist ein eigenes kleines Godot-Projekt (`.gdignore` hält es aus dem Spiel heraus).
  `config/name` ist gleich wie im Spiel, deshalb teilen sich beide `user://account.cfg` (Anmeldung).
- Das Spiel wird als ZIP exportiert und entpackt in `<Installationsordner>\game\` abgelegt, daneben
  `KurvenfieberSpiel.exe` (dieselbe Godot-exe ohne Launcher-Daten). Die exe startet die Dateien in ihrem Ordner.
- `publish.py` legt jede Datei unter `files/<2 Zeichen>/<sha256>` ab und schreibt `manifest.json`.
  Gleiche Datei = gleicher Name, deshalb lädt ein Update nur, was sich geändert hat.
- Homepage: `api.php?a=update` (Manifest, ohne Anmeldung), `api.php?a=file&h=…` / `&f=launcher`
  (mit Anmeldung + Freigabe, Auslieferung über Nginx `/_spieldatei/`), `download.php` (Setup).
- Launcher-Version: `config/version` in `launcher/project.godot`. Wird sie erhöht, aktualisieren sich
  alle installierten Launcher beim nächsten Start selbst.
- Test ohne Windows: `KF_INSTALL_DIR=… KF_API=http://127.0.0.1:8099/api.php KF_AUTO=1 KF_USER=… KF_PASS=…`
