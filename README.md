# Zug-Info

Offline-Hilfsmittel für Fahrdienstleiter: Zugnummern mit Halten je Bahnhof,
Bahnhöfe mit Gleisen und Besonderheiten sowie Sperrungen an Bahnhofsgleisen
und Strecken. Optimiert für Android-Tablets (Samsung Galaxy Tab S10 FE) mit
Stifteingabe.

## Eigenschaften

- **Komplett offline.** Die Release-APK hat keine `INTERNET`-Berechtigung
  (wird im Manifest ausdrücklich entfernt; der CI-Build bricht ab, falls sie
  doch auftaucht). App-Backups sind abgeschaltet (`allowBackup=false`), damit die Daten das
  Gerät nicht über Cloud-Backups verlassen.
- **Lokale Datenbank** (SQLite über `sqflite`) im App-eigenen Speicher.
- **Tablet-Layout:** Navigationsleiste links, Liste und Details nebeneinander
  ab 840 dp Breite; auf schmalen Bildschirmen Liste mit eigener Detailseite.
- **Deutsche Oberfläche.**

## Datenmodell

| Tabelle    | Inhalt |
|------------|--------|
| `zug`      | Einheit auf dem Gleis: Art Z (Zug), RAbt (Rangierabteilung) oder Wg (abgestellte Wagen); Nummer (1–99999, je Art eindeutig, Pflicht bei Z und RAbt); Richtung ←/→ (bezogen aufs Gleisbild, nicht bei Wg), bei Z mit optionalem Ziel-Kürzel (→XPWG, BNY←); Bezeichnung als Präfix (Z: Bauz, Sperrf, Lz; RAbt: RAbt, Rf; frei); Wg: Anzahl und/oder Länge in m, bei Schadwagen Wagennummer und Abstellzeitpunkt; Zusatzinfo (z. B. „aus Z47508“) als Bemerkung; aktueller Standort (Gleis) mit Reihenfolge auf dem Gleis (mehrere Einträge je Gleis, auch gemischt); künftige Nummern nacheinander („wird Z 55509 ab BHG“, dann „… ab BNY“) und frühere Nummern; Besonderheiten (auSend, KV, LÜ A/B/C/D; LÜ B/C/D mit rotem Rahmen), Bemerkung |
| `halt`     | Zug × Bahnhof: Gleis (optional), Reihenfolge im Laufweg, Durchfahrt, Lokwechsel/Personalwechsel/Pause je mit Dauer in Minuten, Uhrzeit für Personalwechsel und Pause (bekannt oder „geschätzt“), neue Zugnummer ab diesem Bahnhof, Bemerkung |
| `bahnhof`  | Name und/oder Kürzel (2–4 Buchstaben, optional -Ziffer, z. B. DG, BHG, BHWX-1), Infos, aktuelle Besonderheiten. Höchstens 5 je Arbeitsplatz |
| `gleis`    | Bahnhof, Gleisnummer (1–999, je Bahnhof eindeutig), Bemerkung, Lage im schematischen Gleisbild (Spalte links/Mitte/rechts, Zeile 1–14) |
| `sperrung` | Art (UV, X, BGL, F), Ort: Bahnhofsgleis (Bahnhof + Gleis) oder Strecke (von/nach Bahnhof + Streckengleis), aktiv/aufgehoben, Bemerkung |

| `notiz`    | Notiz zu Zug, Bahnhof oder allgemein: handschriftlich als Bild (PNG) und/oder per Tastatur als Text, Zeitstempel. Keine Handschrifterkennung |
| `einstellung` | Geräteeinstellungen (Dunkelmodus), werden nicht übergeben |
| `archiv`   | Frühere komplette Datenstände dieses Geräts als JSON, mit Zeitpunkt und Anlass |

**Übergabe:** Ein empfangener Datenstand ersetzt die eigenen Daten
(`ZugInfoRepository.ersetzeDurch`). Vorher wird der alte Stand automatisch
im Archiv abgelegt und bleibt unter „Archiv“ lesbar, z. B. für Notizen, die
im neuen Stand fehlen. Archivierte Stände werden nach 30 Tagen automatisch
gelöscht (beim App-Start, nach jeder Übergabe und beim Öffnen des Archivs). Das läuft in einer Transaktion: schlägt der Import
fehl, bleibt alles beim Alten.

**Verschieben / Nummernwechsel:** `ZugInfoRepository.verschiebe(zugId, gleisId)`
setzt den Standort (auch in einen anderen Bahnhof, ans rechte Gleisende). Hat
der Zug einen „wird“-Hinweis für den Zielbahnhof, wechselt die Nummer; die alte
bleibt in `vorherigeNummern` („war Z 60415“). Gesperrte Gleise blockieren
nicht, die App zeigt aber eine Warnung. `macheRueckgaengig` stellt den Zustand
vorher wieder her. Drag & Drop kommt mit dem Gleisbild; bis dahin gibt es in
der Zug-Detailansicht einen Knopf zum Verschieben.

Löschen eines Bahnhofs oder Zuges löscht abhängige Gleise, Halte und
Sperrungen mit.

## Annahmen (bitte prüfen)

1. Besonderheiten (auSend, KV, LÜ A/B/C/D) gehören zum **Zug**, nicht zu einem
   einzelnen Halt.
2. Gleisnummern sind reine Zahlen von 1 bis 999 (keine Buchstaben wie „3a“).
   Gleise haben keine Uhrzeiten.
3. Bei **Durchfahrt** gibt es keinen Lokwechsel, Personalwechsel oder Pause.
   Die Gesamt-Haltezeit ist die Summe der Einzeldauern (nacheinander).
4. Eine Strecke ist das Stück zwischen zwei Bahnhöfen; das gesperrte
   Streckengleis ist freier Text (z. B. „Regelgleis“ oder „1“).
5. Uhrzeiten gibt es nur für Personalwechsel und Pause (keine Ankunft/Abfahrt).
6. Ein Gerät ist ein Arbeitsplatz; die Grenze von 5 Bahnhöfen gilt beim
   Anlegen, nicht für empfangene Übergaben.
7. Dunkelmodus ist Standard und umschaltbar.
8. Wg brauchen keine Nummer. Bezeichnungen sind frei eintragbar, die
   Vorschläge sind nur Abkürzungen zum Antippen.
9. „Unsigniert“ heißt: keine eigene Signatur bzw. kein Play Store. Android
   installiert nur signierte APKs, deshalb ist die Release-APK mit dem
   Debug-Schlüssel des Build-Rechners signiert.
10. Paketname: `de.zuginfo.app`.

## APK bauen

GitHub Actions baut bei jedem Push eine Release-APK
(`.github/workflows/build-apk.yml`). Unter **Actions → APK bauen → Artefakte**
liegt `zug-info-apk`. Auf dem Tablet die Installation aus unbekannten Quellen
erlauben und die APK öffnen.

Lokal (Flutter 3.50 stable):

```sh
flutter pub get
flutter test
flutter build apk --release
```

## Noch nicht enthalten

- Zeichenfläche für handschriftliche Notizen (Datenmodell ist vorbereitet)
- Die Übertragung zwischen Tablets bei Dienstübergabe (Senden/Empfangen).
  Datenformat, Archivierung und Ersetzen sind vorbereitet.
