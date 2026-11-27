# SmartFamily – Masterdatei

> App-Name: **SmartFamily** (Home-Bildschirm, Manifest, Titel). Siri-Kurzbefehl heißt weiterhin „Einkauf“. GitHub-Projekt: `einkauf`.

> **Für Claude:** Lies diese Datei vollständig, bevor du etwas änderst. Sie ist die einzige Quelle der Wahrheit
> für dieses Projekt. Nach jeder Änderung: Abschnitt „Änderungsprotokoll" ergänzen und `APP_VERSION` in
> `index.html` erhöhen. Sprache der App und der Antworten an den Besitzer: Deutsch (Österreich).

## 1. Ziel

Eine gemeinsame Einkaufsliste für einen Haushalt in **1040 Wien**, die

1. sich wie Bring! bedienen lässt (Kacheln antippen statt Text abhaken),
2. von zwei Erwachsenen auf **iPhones** live gemeinsam bearbeitet wird,
3. per **Siri** befüllt werden kann („Hey Siri, Einkauf" → „Milch und Brot"),
4. **lernt**, was regelmäßig gekauft wird, und es rechtzeitig vorschlägt,
5. die Liste bei allen Wiener Online-Supermärkten vergleicht (gurkerl.at, Alfies; optional BILLA über foodora, Wolt) – inkl. Liefergebühren,
7. **Rezepte** kennt: „Rindsuppe“ (in der App oder per Siri) setzt alle gespeicherten Zutaten auf die Liste,
9. **Strichcodes scannt**: Produkt erkennen (Open Food Facts), automatisch auf die Liste, Code merken für die genaue Suche im Preisvergleich,
8. eine **Copy-&-Paste-Bestellliste** für den günstigsten Shop erzeugt.

Alles muss **kostenlos** bleiben.

## 2. Entscheidungen des Besitzers (Stand 27.11.2026)

| Thema | Entscheidung |
|---|---|
| Geräte | 2 Erwachsene, nur iPhones |
| Shops | „Alle möglichen“ Wiener Online-Shops. Stand Nov. 2026 liefern selbst nur noch **gurkerl.at** und **Alfies** (beide Standard). INTERSPAR (Sep. 2025), BILLA (Ende Jän. 2026, jetzt über foodora) und HOFER (30.6.2026) haben die eigene Hauszustellung in Wien eingestellt (laut ORF/medianet). Optional zuschaltbar: **BILLA über foodora**, **Wolt** (Express, meist teurer). Amazon entfällt (blockiert Abrufe). Liste `SHOPS` in `index.html`; Auswahl in `settings.shops`. |
| Preisvergleich | **Kombiniert:** zuerst Browser am PC (alle Shops). PC aus → Cloud, nur gurkerl.at; nicht geprüfte Shops als `status:not_checked, reason:pc_off` → App zeigt Infofenster. Besitzer kann PC starten und neu vergleichen. |
| Strichcode | Vollautomatisch: scannen → bekannt? sofort auf die Liste → sonst Open Food Facts (gratis) → sonst einmalig Name eingeben, danach erkannt. Durchgehend scannen möglich. Kein Foto-KI (kostet Geld; Besitzer will alles gratis). |
| Rezepte | Einmal anlegen, dann per Name (App oder Siri) alle Zutaten auf die Liste. App: Abhak-Liste; Siri: alle Zutaten. |
| Marken | Eure Marke + günstigere Alternative zeigen, Besitzer entscheidet pro Artikel (`pref`: alt / exact / cheap) |
| Aufteilen | Ja, aber nur wenn Ersparnis ≥ Mindestbetrag (Standard 3 €, in der App einstellbar) |
| Aktionen | Aktionspreise berücksichtigen, Kundenkarten-Preise extra kennzeichnen |
| Lernen | Start bei null, Vorschläge schon ab dem **2. Kauf** (statt nach 1 Monat) |
| Nutzerkreis | **Nur die eigene Familie** (Entscheidung 27.11.2026). Kein Angebot für Freunde/Fremde → keine eigene Anmeldung, kein Mehrbenutzer-System, keine Datenschutzerklärung/Offenlegung nötig. Falls sich das ändert: Konzept aus dem Chat vom 27.11.2026 (Supabase Auth, Datenschutzerklärung nach Art. 13 DSGVO, Offenlegung § 25 MedienG, ab 14 Jahren, Konto löschen/Export) umsetzen. |
| Bestellen | Macht immer der Mensch selbst. Nie automatisch bestellen oder bezahlen. |
| Design | **Ab 1.3.0 Premium-Dunkel:** Navy #071B3A, Electric Blue #087BFF (Hauptknöpfe), Neon Green #65E500 (Artikel auf der Liste, aktiver Tab, „Günstigster“), weiße Schrift, dezente Glanzverläufe, nur iPhone-Systemschriften. Bring!-Bedienprinzip, **nicht** Bring!-Optik. Logo kommt separat als Grafik. |

## 3. Aufbau (alles gratis)

```
iPhone (Home-Bildschirm-App)  ──►  GitHub Pages (hostet die App-Dateien)
        │                                   ▲
        │ fetch /rest/v1/rpc/...            │ git push = automatisches Update
        ▼                                   │
Supabase (Datenbank, Free Plan)  ◄── Siri-Kurzbefehl (add_text)
        ▲
        └── wöchentlicher Preisvergleich (Claude, geplante Aufgabe) → save_report
```

- **Hosting:** GitHub Pages, öffentliches Repo `einkauf`. Jeder Push ist nach ca. 1 Minute live.
- **Datenbank:** Supabase Free. Hinweis: Gratis-Projekte werden nach längerer Inaktivität pausiert (laut Supabase ca. 1 Woche ohne Zugriffe) – bei wöchentlicher Nutzung kein Problem; sonst im Dashboard „Restore".
- **Sicherheit:** Kein Login. Jeder Haushalt hat einen zufälligen 12-stelligen **Haushalts-Code**. Tabellen sind per Row Level Security komplett gesperrt; Zugriff nur über die Funktionen in `schema.sql`, die den Code prüfen. Der Supabase-Key in `index.html` ist der öffentliche *Publishable/anon key* – das ist so vorgesehen. Den *Secret/service_role key* **niemals** in Dateien schreiben.
- **Updates aufs iPhone:** `sw.js` lädt immer zuerst die neueste Version aus dem Netz. Ein Update ist beim nächsten Öffnen der App da – ohne Neuinstallation.

## 4. Dateien

| Datei | Inhalt |
|---|---|
| `index.html` | Die komplette App (HTML, CSS, JS in einer Datei). Oben: `CONFIG` mit Supabase-URL und Key. Leer = Demo-Modus. Externe Dienste: ZXing 0.21.3 (Strichcode-Leser, von unpkg.com bei Bedarf geladen, da Safari keinen eingebauten Barcode-Leser für Web-Apps hat) und Open Food Facts API (Produktnamen). |
| `schema.sql` | Datenbank: Tabellen + Funktionen. Mehrfach ausführbar. |
| `sw.js` | Service Worker (Offline + automatische Updates). Bei Änderung `CACHE`-Nummer erhöhen. |
| `manifest.webmanifest`, `icons/` | App-Name und Icons für den Home-Bildschirm. |
| `MASTER.md` | Diese Datei. |
| `CLAUDE.md` | Kurzer Verweis für Claude auf diese Datei. |

## 5. Datenmodell (Supabase)

- `households` (id, **code**, name, settings jsonb `{minSplit, brand}`)
- `members` (household, name) – wer die Liste nutzt
- `items` (id uuid, household, name, qty, status `list|recent`, pref `alt|exact|cheap`, added_by, updated_at, **ean**)
- `purchases` (household, name, buyer, bought_at) – Grundlage fürs Lernen
- `reports` (household, report jsonb, created_at) – Ergebnisse des Preisvergleichs (die letzten 12)
- `recipes` (id, household, name, items jsonb `[{name, qty}]`) – `add_text` erkennt Rezeptnamen („Rindsuppe“, „Rezept Rindsuppe“, „Zutaten für Rindsuppe“)

**Funktionen (alle per `POST {URL}/rest/v1/rpc/<name>`, Header `apikey: <KEY>`, JSON-Body):**

| Funktion | Parameter | Zweck |
|---|---|---|
| `create_household` | p_name, p_member | neue Liste, gibt `{code}` |
| `join_household` | p_code, p_member | beitreten / Namen ergänzen |
| `get_state` | p_code | alles laden (household, items, purchases, members, report) |
| `upsert_item` | p_code, p_id, p_name, p_qty, p_status, p_pref, p_by | Artikel anlegen/ändern |
| `buy_items` | p_code, p_ids uuid[], p_by | als gekauft markieren + Kauf speichern |
| `delete_item` | p_code, p_id | löschen |
| `add_text` | p_code, p_text, p_by | Freitext „2 Milch, Brot und Eier" → Artikel. Gibt Satz für Siri zurück |
| `add_scanned` | p_code, p_ean, p_name, p_by | Strichcode: bekannter Code → auf die Liste; sonst mit p_name anlegen + Code merken; null = unbekannt |
| `add_items` | p_code, p_items jsonb, p_by | mehrere Artikel `[{name, qty}]` auf die Liste |
| `save_recipe` | p_code, p_id, p_name, p_items | Rezept speichern (Name eindeutig pro Haushalt) |
| `delete_recipe` | p_code, p_id | Rezept löschen |
| `save_settings` | p_code, p_settings | Einstellungen (`minSplit`, `shops`) |
| `save_report` | p_code, p_report | Preisvergleich speichern |

## 6. Lernlogik (in `index.html`, Funktion `learn()`)

Pro Artikelname: Kauftage sammeln (mehrere Käufe am selben Tag = 1). Ab 2 Kauftagen: Rhythmus = Durchschnitt der
Abstände. „Fällig", wenn heute ≥ letzter Kauf + Rhythmus − 15 % (mind. 1 Tag). Fällige Artikel erscheinen
unter „Bald fällig" (gestrichelte Kachel).

## 7. Preisvergleich (kombiniert: PC wenn möglich, sonst Handy/Cloud)

**Auslöser:** (a) geplante Aufgabe jeden Samstag früh, (b) Knopf „Preisvergleich jetzt starten“ in der App – öffnet Claude mit
Shops, Haushalts-Code und Liste (und kopiert den Text in die Zwischenablage).

**Ablauf für Claude:**

1. **Zuerst den PC versuchen:** Browser der Claude-Desktop-App (built-in browser). Antwortet der PC → alle gewählten Shops im
   Browser prüfen (Adresse 1040 Wien), Ergebnis per JavaScript auf der App-Seite mit `save_report` speichern.
2. **PC aus/nicht erreichbar → Cloud:** nur gurkerl.at über Produktseiten (Web-Abruf). Alle anderen Shops im Report als
   `{"name":"Alfies","status":"not_checked","reason":"pc_off"}` eintragen. Ergebnis als Nachricht an den Besitzer mit
   Hinweis: „Alfies nicht geprüft – PC war aus. PC starten und ‚Preisvergleich jetzt starten‘ tippen.“
   Die App zeigt nicht geprüfte Shops als gelbes Infofenster.
3. Hat ein Artikel eine **EAN**, damit exakt das Produkt suchen (genaueste Zuordnung). Regeln: feste Produkt-Zuordnung pro Stammartikel und Shop (einmal mit dem Besitzer bestätigen, Links merken),
   `pref` beachten (alt / exact / cheap), Aktionspreise berücksichtigen, Kundenkarten-/Xtra-Preise markieren,
   Liefergebühr + Mindestbestellwert jedes Mal frisch lesen. **Nie Preise raten**; fehlt etwas → „nicht geprüft“.
4. Günstigsten Einzel-Shop und günstigsten Mix (nur wenn Ersparnis ≥ `minSplit`) berechnen.
5. Nichts in den Warenkorb legen, nichts bestellen, nicht einloggen.

**Stand der Tests (27.11.2026):**
- gurkerl.at: Suche per Web-Abruf leer, **Produktseiten** (`https://www.gurkerl.at/<id>-<name>`) zeigen Preis und Xtra-Preis → ohne PC prüfbar.
- alfies.at: Produkt- und Suchseiten laden Preise erst im Browser (Web-Abruf ohne Preise; robots.txt erlaubt alles) → nur mit PC.
- foodora / Wolt: noch nicht getestet, vermutlich nur mit PC.
- Offen: Wie die Samstags-Aufgabe die Liste liest (der Knopf in der App liefert sie mit).

**Format von `p_report`:**

```json
{
  "created_at": "2026-11-28T07:00:00Z",
  "recommended": "gurkerl.at",
  "shops": [
    { "name": "Alfies", "status": "not_checked", "reason": "pc_off" },
    { "name": "gurkerl.at", "url": "https://www.gurkerl.at", "slot": "Morgen 8–10 Uhr",
      "goods": 47.40, "shipping": 2.90, "available": 9, "total_items": 9, "missing": [],
      "items": [ { "name": "Vollmilch", "product": "Schärdinger Vollmilch 3,5 % 1 l", "qty": "2", "price": 3.18, "promo": false } ] }
  ],
  "split": { "total": 53.10, "saving": -2.80,
             "parts": [ { "shop": "gurkerl.at", "count": 6, "goods": 31.20, "shipping": 2.90 } ] },
  "alternatives": [ { "item": "Kaffeebohnen 1 kg", "ours": "€ 15,49", "alt": "Eigenmarke € 12,99", "save": 2.50 } ]
}
```

`saving` = (günstigster Einzel-Shop) − (Mix); negativ = Mix ist teurer.

## 8. Siri-Kurzbefehl „Einkauf"

Aktionen in der Kurzbefehle-App: *Nach Eingabe fragen* („Was soll auf die Liste?") → *Inhalte von URL abrufen*
(POST `{URL}/rest/v1/rpc/add_text`, Header `apikey`, JSON: `p_code`, `p_text` = Eingabe, `p_by` = Name) →
*Ergebnis anzeigen* (Inhalte der URL). Die nötigen Werte kopiert die App unter Familie → „Siri-Daten kopieren".

## 9. So arbeiten wir weiter (Updates)

**Automatisch (empfohlen):** In einem neuen Claude-Chat schreiben:
„Arbeite an meiner Einkaufs-App im GitHub-Repo `<dein-name>/einkauf`: …gewünschte Änderung…".
Claude hängt das Repo an, liest diese Datei, ändert die Dateien, pusht → nach ca. 1 Minute live, beim
nächsten Öffnen auf beiden iPhones aktiv. (Voraussetzung: GitHub ist mit Claude verbunden.)

**Falls Claude nicht pushen kann:** Claude schickt die geänderten Dateien; auf github.com im Repo
„Add file → Upload files" → Dateien reinziehen → „Commit changes".

**Wenn sich `schema.sql` ändert:** Claude sagt es dazu. Dann einmal in Supabase → SQL Editor die neue
`schema.sql` komplett ausführen (sie ist so geschrieben, dass das gefahrlos geht; Daten bleiben erhalten).

**Regeln für Claude bei Änderungen:**
- `CONFIG` in `index.html` (URL/Key) nie überschreiben oder leeren.
- Datenbank-Änderungen nur additiv (`if not exists`, `create or replace`), nie Daten löschen.
- Neue Funktionen in Tabelle Abschnitt 5 eintragen; Änderungsprotokoll pflegen; `APP_VERSION` erhöhen.
- Vor dem Push die App im Demo-Modus testen (kein Fehler in der Konsole).

## 10. Offene Punkte / Ideen

- [ ] Alle Shops auf Lesbarkeit testen (PC-Browser), dann wöchentlichen Cloud-Preisvergleich als geplante Aufgabe einrichten (nach Einrichtung von GitHub + Supabase)
- [ ] Klären, wie die Cloud-Aufgabe die aktuelle Liste bekommt
- [ ] Feld für Shop-Produktlinks pro Artikel (z. B. `items.links jsonb`) ergänzen
- [ ] Erinnerung per Push (iOS-Web-Push ab Home-Bildschirm-App möglich) – optional
- [ ] Mehrere Listen (z. B. Drogerie, Party) – optional
- [ ] **Idee (geparkt 27.11.2026): Claude bestellt.** Nur mit PC + Claude-Desktop-App, Besitzer einmal selbst im Shop
      eingeloggt, Zahlungsart im Shop-Konto hinterlegt. Zwei Varianten: (a) Claude füllt nur den Warenkorb, Besitzer bestellt
      und bezahlt selbst in der Shop-App am iPhone (Warenkorb-Sync testen); (b) Claude schickt Zusammenfassung (Artikel, Summe,
      Lieferfenster) und bestellt erst nach ausdrücklichem „Ja" im Chat – nie automatisch, Zahlungsfreigaben/Codes macht der
      Besitzer. Claude tippt nie Passwörter oder Kartendaten ein.

## 11. Änderungsprotokoll

| Version | Datum | Änderung |
|---|---|---|
| 1.3.0 | 27.11.2026 | Redesign Premium-Dunkel (nur CSS/Farben, Manifest-Farben, Cache-Name `smartfamily-v2`); keine Logikänderung |
| 1.2.1 | 27.11.2026 | App heißt jetzt SmartFamily |
| 1.2.0 | 27.11.2026 | Strichcode-Scanner (ZXing + Open Food Facts), EAN pro Artikel, EAN im Preisvergleich-Text |
| 1.1.0 | 27.11.2026 | Rezepte (App + Siri), kombinierter Preisvergleich mit Infofenster, Knopf „Preisvergleich jetzt starten“, Shop-Auswahl (gurkerl, Alfies, foodora, Wolt) |
| 1.0.1 | 27.11.2026 | Shops geändert: gurkerl.at + Alfies im Fokus, BILLA und Amazon entfernt |
| 1.0.0 | 27.11.2026 | Erste Version: Kachel-Liste, Lernen ab 2. Kauf, Preisvergleich-Ansicht (Daten per `save_report`), Bestellliste mit Kopieren, Familie & Siri, Demo-Modus, Supabase-Schema |

## 12. Links

- Anleitung (Claude Doc): https://claude.ai/artifact/8DUXzuzs47wNJBXheXGPud
- App-Entwurf (Demo): https://claude.ai/artifact/XwgyJvM2SHsUcgbmAPPcog
- Design-Entwurf (Canvas): https://claude.ai/artifact/JcNmxGRbhjneQG6ZtG5adX
- Live-App: https://DEIN-NAME.github.io/einkauf/ (nach Schritt 1 eintragen)
