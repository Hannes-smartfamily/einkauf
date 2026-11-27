# SmartFamily 1.3.0 – Redesign: Prüfbericht und Änderungen

Datum: 27.11.2026 · Grundlage: SmartFamily 1.2.1 · Sicherung der Originale: `smartfamily-backup-20261127-0958` (Ordner + ZIP)

## 1. Prüfung des Projekts

| Prüfpunkt | Ergebnis |
|---|---|
| Heißt der Service Worker `sw.js` oder `smartfamily.js`? | **`sw.js`.** Eine Datei `smartfamily.js` gibt es im Projekt nicht. Die gesamte App-Logik steht in `index.html`. |
| Stimmen Registrierung und Dateiname überein? | **Ja.** `index.html` registriert `navigator.serviceWorker.register('sw.js')`, die Datei heißt `sw.js`. Registrierung nur unter https und nicht in der claude.ai-Vorschau. |
| Sind alle Manifest-Icons vorhanden? | **Ja.** `icons/icon-192.png` (192×192) und `icons/icon-512.png` (512×512) aus dem Manifest existieren, ebenso `icons/icon-180.png` (180×180) für `apple-touch-icon`. |
| Funktionieren Cache-Version und Aktualisierung? | **Ja.** Strategie „Netz zuerst“: Online kommt immer die neueste Datei, offline die zuletzt gespeicherte. `skipWaiting` + `clients.claim` + Neuladen bei `controllerchange`. Beim Aktivieren werden alle Caches mit anderem Namen gelöscht. Test: Seite offline neu geladen → App startet aus dem Cache `smartfamily-v2`. |

Hinweise ohne Handlungsbedarf:
- Der Strichcode-Leser (ZXing von unpkg.com) und Open Food Facts liegen auf fremden Servern und werden vom Service Worker bewusst nicht gespeichert. Scannen braucht daher Internet. Das war schon vorher so.
- Das 512-px-Icon ist als `"any maskable"` eingetragen. Sobald das neue Logo kommt, sollte es mit etwas Rand gestaltet werden, damit Android beim runden Zuschnitt nichts abschneidet.

## 2. Geänderte Dateien

### index.html (1.2.1 → 1.3.0)
- **Nur Gestaltung**, keine Änderung an Funktionen, Datenbankaufrufen, Siri, Scanner, Open Food Facts, Lernen, Vergleich, Bestellen oder Familie.
- Neuer `<style>`-Block: Navy-Hintergrund mit leichtem Blau-Verlauf oben, Karten in dunklem Blau mit feinem Glanz und Schatten, weiße Schrift, Knöpfe in Electric Blue mit Glanz, „Auf der Liste“-Kacheln, „Bestellt“/„Auf die Liste“ und „Günstigster“ in Neon Green mit Navy-Schrift, aktiver Tab neon, Tab-Leiste mit Weichzeichner, dunkle Eingabefelder, sichtbarer Fokusrahmen, weniger Animation bei „Bewegung reduzieren“.
- Nur iPhone-Systemschriften (SF Pro), keine externen Schriften, kein Framework.
- `theme-color` → `#071B3A`; Statusleiste `black-translucent` (weiße Uhrzeit über dunklem Hintergrund; Abstand zur Notch bleibt über `safe-area`).
- Feste Farben in einzelnen Bausteinen auf das neue Farbschema umgestellt: Rezept-Häkchen, Shop-Häkchen, Scan-Rahmen, Rezept-Textfeld, Scan-Knopf, Siri-Karte, Avatar-Farben.
- `APP_VERSION` → `1.3.0`.

### manifest.webmanifest
- `background_color` und `theme_color` → `#071B3A` (Startbildschirm und Fensterfarbe). Name, Icons, Start-URL unverändert.

### sw.js
- Cache-Name `einkauf-v1` → `smartfamily-v2`. Dadurch wird der alte Cache beim ersten Start gelöscht und das iPhone lädt das neue Design sicher. Logik unverändert.

### MASTER.md
- Design-Entscheidung und Änderungsprotokoll (1.3.0) ergänzt.

## 3. Unverändert
`schema.sql` (Supabase, SQL, RLS, Funktionen), `CLAUDE.md`, `icons/` (Logo folgt separat).
