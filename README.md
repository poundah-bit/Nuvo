# Zug-Info

Offline-Hilfsmittel für Fahrdienstleiter: Zugnummern mit Halten je Bahnhof,
Bahnhöfe mit Gleisen und Besonderheiten sowie Sperrungen an Bahnhofsgleisen
und Strecken. Optimiert für Android-Tablets (Samsung Galaxy Tab S10 FE) mit
Stifteingabe.

## Eigenschaften

- **Offline.** Der App-Code sendet keine Daten. Die `INTERNET`-Berechtigung
  ist nur für den einmaligen, per Knopf ausgelösten Download des
  Handschrift-Modells (ML Kit Digital Ink, Deutsch) vorhanden; Android kennt
  keine Berechtigung nur für einen Download (Entscheidung Rocco, 2026-12-05).
  Unverschlüsselte Verbindungen sind verboten (`network_security_config`),
  der CI-Build zeigt alle Berechtigungen in der Zusammenfassung an. App-Backups sind abgeschaltet (`allowBackup=false`), damit die Daten das
  Gerät nicht über Cloud-Backups verlassen.
- **Lokale Datenbank** (SQLite über `sqflite`) im App-eigenen Speicher.
- **Tablet-Layout:** Navigationsleiste links, Liste und Details nebeneinander
  ab 840 dp Breite; auf schmalen Bildschirmen Liste mit eigener Detailseite.
- **Deutsche Oberfläche.**

## Datenmodell

| Tabelle    | Inhalt |
|------------|--------|
| `zug`      | Zugnummer (1–99999, eindeutig), Besonderheiten (auSend, KV, LÜ B/C/D), Bemerkung |
| `halt`     | Zug × Bahnhof: Gleis (optional), Reihenfolge im Laufweg, Durchfahrt, Lokwechsel/Personalwechsel/Pause je mit Dauer in Minuten, Uhrzeit für Personalwechsel und Pause (bekannt oder „geschätzt“), neue Zugnummer ab diesem Bahnhof, Bemerkung |
| `bahnhof`  | Name und/oder Kürzel (2–4 Buchstaben, optional -Ziffer, z. B. DG, BHG, BHWX-1), Infos, aktuelle Besonderheiten. Höchstens 5 je Arbeitsplatz |
| `gleis`    | Bahnhof, Gleisnummer (1–999, je Bahnhof eindeutig), Bemerkung, Lage im schematischen Gleisbild (Spalte links/Mitte/rechts, Zeile 1–14) |
| `sperrung` | Art (UV, X, BGL, F), Ort: Bahnhofsgleis (Bahnhof + Gleis) oder Strecke (von/nach Bahnhof + Streckengleis), aktiv/aufgehoben, Bemerkung |

| `notiz`    | Notiz zu Zug, Bahnhof oder allgemein: handschriftlich als Bild (PNG) und/oder Text, Kennzeichen „per Handschrifterkennung“, Zeitstempel |
| `einstellung` | Geräteeinstellungen (Dunkelmodus, Texterkennung), werden nicht übergeben |
| `archiv`   | Frühere komplette Datenstände dieses Geräts als JSON, mit Zeitpunkt und Anlass |

**Übergabe:** Ein empfangener Datenstand ersetzt die eigenen Daten
(`ZugInfoRepository.ersetzeDurch`). Vorher wird der alte Stand automatisch
im Archiv abgelegt und bleibt unter „Archiv“ lesbar, z. B. für Notizen, die
im neuen Stand fehlen. Archivierte Stände werden nach 30 Tagen automatisch
gelöscht (beim App-Start, nach jeder Übergabe und beim Öffnen des Archivs). Das läuft in einer Transaktion: schlägt der Import
fehl, bleibt alles beim Alten.

Löschen eines Bahnhofs oder Zuges löscht abhängige Gleise, Halte und
Sperrungen mit.

## Annahmen (bitte prüfen)

1. Besonderheiten (auSend, KV, LÜ B/C/D) gehören zum **Zug**, nicht zu einem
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
7. Dunkelmodus ist Standard; Handschrift-Texterkennung ist standardmäßig an
   und abschaltbar.
8. „Unsigniert“ heißt: keine eigene Signatur bzw. kein Play Store. Android
   installiert nur signierte APKs, deshalb ist die Release-APK mit dem
   Debug-Schlüssel des Build-Rechners signiert.
9. Paketname: `de.zuginfo.app`.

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

- Zeichenfläche für handschriftliche Notizen und die Texterkennung
  (Datenmodell und Einstellung sind vorbereitet)
- Die Übertragung zwischen Tablets bei Dienstübergabe (Senden/Empfangen).
  Datenformat, Archivierung und Ersetzen sind vorbereitet.
