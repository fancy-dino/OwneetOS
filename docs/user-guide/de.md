---
title: Das vollständige Handbuch
subtitle: Alles, was deine Konsole kann, Schritt für Schritt
contents: Inhalt
version: Für OwneetOS 0.1
back: owneetos.org
backtext: OwneetOS macht aus einem PC eine Spielkonsole, die du mit dem Controller vom Sofa aus bedienst: deine Spiele von Steam und GOG, deine eigenen Spiele für andere Konsolen mit dem Emulationsprogramm, deine Videos und deine Musik und die Streaming-Apps, die du wählst.
licence: OwneetOS ist freie Software unter der GNU General Public License 3.0 oder später. Steam, GOG und die anderen Namen in diesem Handbuch sind Marken ihrer Inhaber und sagen nur, was mit OwneetOS funktioniert; OwneetOS ist nicht mit ihnen verbunden.
---

## Willkommen

Dieses Handbuch zeigt alles, was OwneetOS kann: wie du es installierst, wie du dich auf der Konsole zurechtfindest und
wie du spielst, schaust und hörst. Jeder Bildschirm darin ist ein echter Bildschirm der Konsole.

### Alles, was du brauchst, ist ein Controller

Du bedienst die ganze Konsole mit einem Controller, vom ersten Start bis zum letzten Spiel. Die Tasten sind so
gezeichnet, wie die Konsole sie unten auf jedem Bildschirm zeigt: {A} wählt, {B} geht zurück, {LB} und {RB} wechseln
zwischen den Bereichen, und {Home} (die mittlere Taste des Controllers) bringt dich immer zur Konsole zurück.

> Mit einem PlayStation- oder Nintendo-Controller zeichnet die Konsole die Tasten dieses Controllers: Dieses Handbuch
> verwendet die von Xbox.

### So ist die Konsole aufgebaut

Die Konsole hat vier Bereiche, nebeneinander in der oberen Leiste: **Home**, **Bibliothek**, **Apps** und
**Einstellungen**. {LB} und {RB} gehen von einem zum anderen. Unten auf jedem Bildschirm sagt dir die Konsole, was jede
Taste dort tut.

## Bevor du beginnst

### Systemanforderungen

| | Mindestens | Empfohlen |
|---|---|---|
| Prozessor | 64 Bit (x86-64) | 64 Bit (x86-64) |
| Firmware | UEFI | UEFI |
| Arbeitsspeicher | 4 GB RAM | 8 GB RAM |
| Grafik | jede Karte | mit Vulkan-Unterstützung |
| Speicher | 32 GB | 32 GB + der Platz für deine Spiele |
| Zum Installieren | ein USB-Stick ab 4 GB | ein USB-Stick ab 4 GB |
| Controller | Bluetooth oder mit Kabel | Bluetooth oder mit Kabel |

> Ohne Vulkan läuft die Konsole im **reduzierten Modus**: Home kann sich nicht über einem laufenden Spiel öffnen, ein
> kurzer Druck auf {Home} tut also nichts, und 2 Sekunden Gedrückthalten schließt das Spiel; Spiele, die Vulkan
> brauchen, starten nicht.

Alles auf dem USB-Stick wird gelöscht, wenn du OwneetOS darauf schreibst: Achte darauf, dass er leer ist.

### Startet dein PC im UEFI-Modus?

1. Öffne in Windows Start, gib `msinfo32` ein und öffne **Systeminformationen**.
2. Suche die Zeile **BIOS-Modus**. **UEFI**: Dein PC eignet sich für OwneetOS. **Legacy**: Der PC startet auf die alte
   Art; die meisten PCs ab 2012 können in ihren Firmware-Einstellungen auf UEFI umgestellt werden (siehe „Den PC vom
   Stick starten“). Ein PC, der nicht umgestellt werden kann, eignet sich nicht für OwneetOS.

> Die Installation löscht die ganze Festplatte, die du wählst, auch Windows. Kopiere vorher, was du behalten willst, auf
> eine andere Festplatte.

## OwneetOS installieren

### OwneetOS herunterladen

OwneetOS ist eine einzige Datei, ein **ISO-Image** von etwa 2 GB. Drücke oben rechts auf owneetos.org auf
**Download**: Der Link führt zu SourceForge, wo der Download startet. Die Datei heißt ungefähr
`owneetos-X.Y.Z-x86_64.iso`, wobei X, Y und Z die Versionsnummer sind.

### Den Download prüfen

Zwei Prüfungen, für alle, die sie möchten. Für die Installation von OwneetOS sind sie nicht nötig.

**Ist die Datei vollständig?** Lade auf derselben Seite auch `owneetos-X.Y.Z-x86_64.iso.sha256` herunter, in denselben
Ordner wie das ISO, und berechne dann den Code der Datei:

- **Windows**: Öffne in diesem Ordner PowerShell und gib `Get-FileHash owneetos-X.Y.Z-x86_64.iso` ein.
- **macOS**: Gib im Terminal, in diesem Ordner, `shasum -a 256 owneetos-X.Y.Z-x86_64.iso` ein.
- **Linux**: Gib in einem Terminal, in diesem Ordner, `sha256sum -c owneetos-X.Y.Z-x86_64.iso.sha256` ein: Es muss
  **OK** sagen.

Öffne unter Windows und macOS die Datei `.sha256` mit einem Texteditor: Ihr langer Code muss derselbe sein wie deiner
(Groß- oder Kleinschreibung spielt keine Rolle). Wenn nicht, lade das ISO erneut herunter.

**Ist sie wirklich von uns?** Du brauchst GnuPG (unter Windows Gpg4win). Lade auch `owneetos-X.Y.Z-x86_64.iso.sig`,
unsere Signatur, und unseren öffentlichen Schlüssel `owneetos.asc` von owneetos.org in denselben Ordner herunter.
Importiere den Schlüssel einmal mit `gpg --import owneetos.asc` und prüfe dann die Signatur mit
`gpg --verify owneetos-X.Y.Z-x86_64.iso.sig`. Es muss **Good signature from "OwneetOS Package Signing"** heißen, mit
dem Fingerabdruck des Hauptschlüssels `FB07 64E1 F8F7 111F C9F1 ACBB 874D 5B9F F4F1 5714`.

### Das heruntergeladene Image schreiben

Alles auf dem Stick wird gelöscht. Du kannst ein kostenloses Programm verwenden, zum Beispiel:

- **balenaEtcher** (Windows, macOS, Linux): Wähle das ISO, wähle den Stick, dann Flash.
- **Ventoy** (Windows, Linux): Installiere es einmal auf dem Stick, dann kopiere das ISO wie jede Datei auf den Stick.
  Der Stick kann auch andere ISOs behalten.

### Den PC vom Stick starten

Stecke den Stick ein, schalte den PC ein und drücke sofort, mehrmals, die Taste für das Bootmenü. Wähle den USB-Stick:
Er erscheint mit seinem Namen oder dem seines Herstellers (z. B. „USB HDD“). Erscheint er zweimal, wähle den Eintrag mit
„UEFI“.

| Hersteller der Hauptplatine | Bootmenü | Firmware-Einstellungen |
|---|---|---|
| Acer | F12 (zuerst „F12 Boot Menu“ in der Firmware einschalten) | F2 (Desktop-PCs: Entf) |
| ASUS | Esc (Laptops), F8 (Desktop-PCs) | F2 oder Entf |
| Dell | F12 | F2 |
| HP | Esc, dann F9 | Esc, dann F10 |
| Lenovo | F12 oder die Novo-Taste | F2 (IdeaPad, Yoga), F1 (ThinkPad, Desktop-PCs) |
| MSI | F11 | Entf |
| Gigabyte | F12 | Entf |
| ASRock | F11 | F2 oder Entf |
| Microsoft Surface | Leiser gedrückt halten, Ein/Aus drücken | Lauter gedrückt halten, Ein/Aus drücken |

Die Tasten können sich von Modell zu Modell ändern: Oft zeigt der PC sie beim Einschalten kurz an. Bei Laptops brauchst
du eventuell Fn zusammen mit der F-Taste.

**Keine Taste funktioniert?** Aus Windows: Einstellungen → System → Wiederherstellung → Erweiterter Start → Jetzt neu
starten, dann „Ein Gerät verwenden“ (der Stick) oder Problembehandlung → Erweiterte Optionen →
UEFI-Firmwareeinstellungen.

**In den Firmware-Einstellungen**, wenn der Stick nicht startet oder der PC auf Legacy steht:

- **Secure Boot: aus.** Oft unter Security, Boot oder Authentication. Manche PCs lassen es erst ändern, nachdem ein
  Firmware-Passwort (Supervisor) gesetzt wurde.
- **Legacy oder CSM: aus**, damit der PC in UEFI startet.
- Speichern und beenden, oft mit F10.

> Mit ausgeschaltetem Secure Boot laufen einige Windows-Spiele mit Anti-Cheat nicht: Sie brauchen Secure Boot und
> laufen nicht unter OwneetOS.

### Erst ausprobieren

Der Stick startet OwneetOS so, wie es ist, ohne Installation: Schau dich um, probiere den Controller und das Netzwerk
aus. Auf die Festplatten des PCs wird nichts geschrieben, und beim Ausschalten bleibt nichts erhalten.

![Vom Stick gestartet: Die Leiste oben installiert es.](user-guide-stick/01-live-home.png)

### Mit dem Controller installieren

Wähle **OwneetOS installieren** auf Home (oder unter Einstellungen → System) und folge den Bildschirmen: keine Tastatur,
keine Maus.

1. Wähle die Festplatte. Es erscheinen nur die internen Festplatten des PCs; Windows und verschlüsselte Festplatten
   sind markiert.
2. Alles auf dieser Festplatte wird gelöscht: Die Konsole bittet dich zu bestätigen, dass du das verstanden hast.
3. Halte {A} drei Sekunden lang gedrückt, um zu beginnen.
4. Wenn sie fertig ist, ziehe den Stick ab und starte neu.

![Die Festplatte wählen.](user-guide-stick/03-disks.png)

![A drei Sekunden lang halten, um zu beginnen.](user-guide-stick/05-confirm-holding.png)

Dual Boot wird derzeit nicht unterstützt.

## Der erste Start

Die Konsole findet den Controller und fragt dann nach Sprache, Netzwerk und Zeitzone. Ohne Internet wähle **Nicht
jetzt: später einrichten**: Spiele auf Laufwerken und DRM-freie Spiele funktionieren auch so.

![Die Sprache: Die Tastatur folgt ihr.](user-guide-first-start/01-language.png)

![Das Netzwerk, für Steam, Streaming und Updates.](user-guide-first-start/03-network.png)

![Die Zeitzone.](user-guide-first-start/06-time-suggested.png)

Um ein Passwort oder einen Namen einzugeben, öffnet die Konsole ihre eigene Tastatur auf dem Bildschirm, die du mit dem
Controller bedienst.

## Home

Home ist der Ort, an dem die Konsole startet und zu dem {Home} dich zurückbringt.

![Home.](user-guide-console/01-home.png)

### Das Spiel oben

Die große Karte oben zeigt das Spiel, das du zuletzt gespielt hast, startbereit: **Spielen** startet es, **Details**
zeigt, wie lange du es gespielt hast, wo es liegt und mehr. Solange ein Spiel oder eine App geöffnet ist, zeigt die Karte
stattdessen diese: **Fortsetzen** bringt dich zurück, **Schließen** schließt sie.

### Zuletzt gespielt und alle deine Spiele

Unter der Karte stehen die Spiele, die du zuletzt gespielt hast, Steam- und lokale Spiele zusammen. {A} startet ein
Spiel, {X} zeigt seine Details, {Menu} seine Optionen. **Alle Spiele** am Ende der Reihe öffnet die Bibliothek.

### Apps

Rechts stehen deine Apps: Videos, Musik, Steam und die Streaming-Apps. Mit mehr als sechs Apps wird der letzte Platz zu
**Alle Apps**, das den Bereich Apps öffnet.

### Benachrichtigungen

Die Glocke in der oberen Leiste zeigt die Benachrichtigungen: ein fertiger Download, ein eingestecktes Laufwerk, ein
Update. {Y} auf Home öffnet ihre Liste.

### Das Schnellmenü

{B} auf Home (und überall, wo es nichts gibt, wohin man zurückgehen kann) öffnet das Schnellmenü: **Ein/Aus-Optionen**
(Standby, Neustart, Ausschalten) und **Steuerung und Funktionen**, das zeigt, was jede Taste tut.

![Das Schnellmenü.](user-guide-console/02-quick-menu.png)

## Bibliothek

Die Bibliothek enthält jedes Spiel deiner Konsole: deine Steam-Spiele und die Spiele auf deinen Laufwerken.

![Die Bibliothek.](library/01-library.png)

### Ein Spiel finden

- {LT} und {RT} wechseln zwischen den Filtern: **Alle**, **Installiert**, **Favoriten**, **Steam** und **Lokal**.
- {Y} sortiert die Spiele: **Zuletzt gespielt**, **Name** oder **Am meisten gespielt**.
- Oben rechts siehst du die Laufwerke und wie viel Platz frei ist. Drücke in der ersten Reihe nach oben und dann {A}, um
  sie alle zu sehen.

![Die Laufwerke und ihr freier Platz.](apps-disks-sort/ads-03-disks-window.png)

### Details und Optionen eines Spiels

{X} auf einem Spiel zeigt seine Details: woher es kommt, wann und wie lange du es zuletzt gespielt hast, auf welchem
Laufwerk es liegt, wo seine Spielstände sind. {Menu} zeigt seine Optionen: es zu deinen Favoriten hinzufügen, sein
Titelbild ändern, es auf ein anderes Laufwerk verschieben, es installieren oder deinstallieren und mehr, je nach Spiel.

![Die Optionen eines Spiels.](home/06-options.png)

### Spiele hinzufügen

**Spiele hinzufügen**, der letzte Platz der Bibliothek, erklärt jeden Weg, Spiele auf die Konsole zu bringen: den
Steam-Shop und den Spieleordner auf einem Laufwerk.

## Spiele

### Steam-Spiele

Jedes Spiel, das du auf Steam besitzt, ist in der Bibliothek, installiert oder nicht. {A} auf einem nicht installierten
Spiel fragt zuerst, dann lädt Steam es herunter; sein Titelbild und die Benachrichtigungen auf Home zeigen den
Fortschritt, und eine Benachrichtigung sagt dir, wann es fertig ist. Das Deinstallieren findest du in den Optionen des
Spiels. Steam selbst muss zuerst installiert sein (Kapitel „Apps“).

Solange Steam auf dem Bildschirm ist, gehört ein kurzer Druck auf {Home} Steam (sein Menü); halte die Taste eine Sekunde
lang gedrückt, um zur Konsole zurückzukehren.

![Ein Steam-Spiel installieren.](library-steam/06-install-question.png)

### Spiele auf einem Laufwerk

Spiele ohne Shop (DRM-freie Spiele, wie die von GOG) kommen in einen Ordner namens `Spiele` im Hauptordner eines Laufwerks oder
USB-Sticks oder auf das eigene Laufwerk der Konsole; der Ordner kann auch `Games` oder seinen Namen in einer anderen
Sprache der Konsole tragen (`Giochi`, `Jeux`, `Juegos`). Ein Ordner pro Spiel, benannt nach dem Spiel, mit beliebigem
Inhalt.

- **Spielfertige Spiele** starten so, wie sie sind, für Linux oder für Windows. Wenn die Konsole nicht erkennen kann,
  welche Datei ein Spiel startet, fragt sie dich einmal und merkt es sich.
- **Spiele mit einem Installer**: Die Konsole installiert sie selbst, im Hintergrund, nachdem sie dir die Lizenz des
  Spiels gezeigt hat.
- Eine `cover.jpg` oder `cover.png` im Ordner eines Spiels wird zu seinem Titelbild.

### Windows-Spiele

Windows-Spiele laufen ohne Windows. Wenn zum ersten Mal ein Windows-Spiel in der Bibliothek ist, lädt die Konsole einmal
herunter, was sie dafür braucht (etwa 650 MB), sobald sie online ist; Einstellungen → System zeigt den Fortschritt. Bis
dahin sagt ein Windows-Spiel, dass es diesen Download braucht.

### Deine eigenen Emulatoren

OwneetOS enthält keine Emulatoren und keine Spiele, macht es aber einfach, deine eigenen zu nutzen. Lege im Hauptordner eines
Laufwerks, neben dem Spieleordner, einen Ordner namens `Emulation` an. Darin kommt ein Ordner pro Konsole, benannt, wie du
willst, mit zwei Ordnern darin: `Emulatoren` mit dem Emulator und `Spiele` mit den Spielen dieser Konsole. Jedes Spiel
erscheint dann in der Bibliothek und startet mit seinem Emulator.

Wenn die Konsole nicht weiß, wie ein Emulator ein Spiel startet, kannst du es in den Details des Spiels einmal für diese
Konsole wählen. Verwende nur Programme, denen du vertraust, und Spiele, die du spielen darfst.

![Ein Spiel deines eigenen Emulators, mit seinen Details.](emulators/emu-02-details.png)

### Der Ordner Sonstiges

Ein Ordner namens `Sonstiges` (oder mit seinem Namen in einer anderen Sprache der Konsole: `Other`, `Altro`, `Autres`,
`Otro`) im Hauptordner eines Laufwerks enthält beliebige Dateien. OwneetOS verwaltet seine Dateien nicht selbst. Das
Emulationsprogramm liest seine Systemdateien aus dem Ordner Sonstiges auf dem eigenen Laufwerk der Konsole.

### Der Controller als Maus

Manche Fenster sind für eine Maus gemacht. Mit einem geöffneten Spiel macht {Home} und dann **Mit dem Zeiger fortsetzen**
den Controller zur Maus: Der linke Stick bewegt den Zeiger, {A} klickt, und du kannst Text mit der Bildschirmtastatur
eingeben. Er schaltet sich von selbst aus, wenn ein anderes Fenster den Bildschirm übernimmt.

![Mit dem Zeiger fortsetzen.](pointer/02-pointer-button.png)

## Apps

Der Bereich Apps enthält jede App deiner Konsole: Videos und Musik, Steam, die Streaming-Apps und das
Emulationsprogramm. Du erreichst ihn mit {LB} und {RB} oder mit **Alle Apps** auf Home.

![Der Bereich Apps: jede App, ihre Filter, die Laufwerke und wie die Apps sortiert sind.](apps-disks-sort/ads-01-section.png)

### Eine App finden

- {LT} und {RT} wechseln zwischen den Filtern: **Alle**, **Spiele**, **Medien**, **Lokal** (sie funktionieren ohne
  Internet) und **Online**. Jeder zeigt, wie viele Apps er hat.
- {Y} sortiert die Apps: **Standardreihenfolge**, **Name** oder **Meistgenutzt**. Die Konsole merkt sich deine Wahl.
- Oben rechts siehst du die Laufwerke und wie viel Platz frei ist. Drücke in der ersten Reihe nach oben und dann {A}, um
  sie alle zu sehen.

![{Y} sortiert die Apps.](apps-disks-sort/ads-04-sort-window.png)

### Eine App installieren

Eine noch nicht installierte App ist abgedunkelt, mit einem Download-Zeichen. Wähle sie mit {A}: Die Konsole sagt dir,
wie viel Platz sie braucht und was sie benötigt, dann **Installieren**. Die Kachel zeigt den Fortschritt; wenn er fertig
ist, ist die App bereit.

![Steam installieren: sein Platz und was es benötigt.](steam-optional/so-03-install-window.png)

Geschützte Videos (in manchen Streaming-Apps) brauchen Widevine von Google: Die Konsole bittet dich, die Bedingungen von
Google zu akzeptieren, wenn du zum ersten Mal eine dieser Apps öffnest.

### Apps öffnen und schließen

{A} öffnet eine App. Eine geöffnete App hat einen grünen Punkt auf ihrer Kachel, und {A} bringt dich zu ihr zurück. Um
aus einer App zur Konsole zurückzukehren, drücke {Home}; in Steam und im Emulationsprogramm halte die Taste eine Sekunde
lang gedrückt (ein kurzer Druck öffnet ihr eigenes Menü). In den Streaming-Apps zeigt {View}, was jede Taste dort tut.

{Menu} auf der Kachel der geöffneten App zeigt ihre Optionen: **Fortsetzen**, **Schließen** und, für die Apps, die du
installiert hast, **Entfernen**. Das Schließen fragt zuerst, mit **Abbrechen** ausgewählt, weil alles, was gerade
läuft, anhält.

![Die Optionen der geöffneten App.](open-app-options/oa-04-tile-options.png)

### Steam

Eine neue Konsole hat kein Steam: Installiere es über seine Kachel wie jede andere App. Beim ersten Start lädt Steam
seine eigenen Dateien herunter (etwa 2,5 GB), es braucht also Internet.

Um es zu entfernen, schließe zuerst Steam, dann {Menu} auf seiner Kachel und **Entfernen**:

- **Entfernen, Spiele behalten** behält deine Spiele, deine Spielstände und deine Anmeldung: Installierst du Steam
  wieder, findest du alles vor.
- **Auch die Spiele entfernen** fragt noch einmal, mit der Zahl der Spiele und dem Platz: Es löscht die Spiele auf
  jedem angeschlossenen Laufwerk und die Spielstände, die nicht in der Steam-Cloud liegen.

![Steam entfernen: die Spiele behalten oder auch entfernen.](steam-optional/so-07-remove-window.png)

### Das Emulationsprogramm

**Emulation** ist eine App mit eigener Oberfläche, für deine eigenen Spiele für andere Konsolen. Installiere sie über
ihre Kachel; sie findet deine Spiele auf den Laufwerken. In einem Spiel öffnet ein kurzer Druck auf {Home} ihr Menü
(Spielstände, Optionen, Beenden), und eine Sekunde Gedrückthalten bringt dich zur Konsole zurück.

## Videos und Musik

**Videos** und **Musik** spielen die Dateien auf deinen Laufwerken und USB-Sticks ab: Lege sie in einen Ordner namens
`Videos` oder `Musik` im Hauptordner eines Laufwerks (oder `Filme`, `Video`, `Lieder`, `Movies`, `Music` und ihre Namen in den
anderen Sprachen). Alles darin zählt, auch Unterordner.

### Videos

Videos zeigt die Ordner so, wie sie sind, mit ihren Bildern. **Weiterschauen** oben bringt die Videos zurück, die du
angefangen hast: {A} macht dort weiter, wo du aufgehört hast, und die Optionen starten sie von vorn.

![Videos.](media/02-videos-top.png)

### Musik

Musik hat zwei Ansichten: **nach Ordner**, wie auf dem Laufwerk, und **nach Künstler und Album**, aus den eigenen
Angaben der Lieder.

![Musik nach Künstler.](media/13-artists.png)

### Der Player

| Taste | Im Player |
|---|---|
| {A} | Pause / Wiedergabe |
| Steuerkreuz links / rechts | 10 Sekunden zurück / vor |
| {LT} {RT} | Vorheriges / nächstes Video oder Lied |
| {X} | Die nächste Audiosprache |
| {Menu} | Untertitel: aus, dann jede Sprache |
| {Y} | Das nächste Video von selbst abspielen, an oder aus |
| {B} | Zurück zur Liste (die Stelle bleibt erhalten) |
| {View} | Was jede Taste tut |

Die Audiospur und die Untertitel, die du wählst, werden zu den bevorzugten für jedes Video. {Home} bringt dich zur
Konsole, während die Musik weiterläuft; die Karte oben auf Home zeigt, was gerade läuft.

![Home, während ein Video läuft.](media-player/03-home-hero.png)

## Laufwerke und USB-Sticks

Die Konsole nutzt jedes Laufwerk und jeden USB-Stick, den du einsteckst: Ihre Spiele, Videos und Musik erscheinen von
selbst.

### Ein Laufwerk mit Spielen einstecken

Wenn du ein USB-Laufwerk mit Spielen (oder Videos, Musik oder einem Ordner Sonstiges) einsteckst, fragt die Konsole:
**Von hier spielen** oder **Auf die Konsole kopieren**. Beim Kopieren wählst du, was kopiert wird und ob das Original vom
USB-Laufwerk gelöscht wird, sobald seine Kopie geprüft ist; dann wählst du das Ziellaufwerk. Bei Dateien mit gleichen
Namen fragt sie einmal: beide behalten oder ersetzen.

![Ein USB-Laufwerk mit Spielen.](emulators-move/emum-12-plugged.png)

![Was kopiert und was vom USB-Laufwerk gelöscht wird.](emulators-move/emum-13-what-to-copy.png)

### Ein Spiel auf ein anderes Laufwerk verschieben

{Menu} auf einem Spiel, dann **Auf ein anderes Laufwerk verschieben**: Die Kopie wird geprüft, bevor das Original
gelöscht wird. Eine Kopie läuft hinter ihrem Fenster weiter: Mit {Home} kannst du die Konsole währenddessen nutzen.

![Ein Spiel verschieben.](emulators-move/emum-02-disks.png)

### Ein Laufwerk für Spiele vorbereiten

Einstellungen → Speicher → **Für Spiele vorbereiten** macht aus einem Laufwerk ein Laufwerk für die Konsole: Alles
darauf wird gelöscht, dann nutzt die Konsole es für Spiele und Medien, und Windows und Mac können es nicht mehr lesen.

### Dateiverwaltung

Einstellungen → Erweitert → **Dateiverwaltung** zeigt die Dateien auf den Laufwerken: die Ordner der Spiele, ihre
Spielstände, die Ordner Sonstiges. Du kannst löschen, was nicht gebraucht wird; die Konsole fragt vorher.

![Die Dateiverwaltung.](file-manager/02-places.png)

### Laufwerk sicher entfernen

Bevor du ein USB-Laufwerk oder einen Stick abziehst, gehe zu Einstellungen → Erweitert → **Laufwerk sicher entfernen**
und wähle es: Eine Benachrichtigung sagt dir, wann du es abziehen kannst. Ein Laufwerk, auf dem eines seiner Spiele
geöffnet ist oder eine Kopie läuft, kann entfernt werden, sobald sie enden.

![Laufwerk sicher entfernen.](remove-disk/rd-02-which-disk.png)

## Einstellungen

Die Einstellungen haben eine Seite pro Thema: Wähle es links, dann seine Einstellungen rechts.

### Netzwerk

Die WLAN-Netze in der Nähe, mit ihrem Signal; wähle eines und gib sein Passwort mit der Bildschirmtastatur ein. Ein
Netzwerkkabel funktioniert von selbst.

![Netzwerk.](user-guide-settings/01-network.png)

### Controller und Bluetooth

Die verbundenen Controller, mit ihrem Akku. **Neuen Controller koppeln** fügt einen Bluetooth-Controller hinzu: Versetze
ihn vorher in den Kopplungsmodus.

![Controller und Bluetooth.](user-guide-settings/02-controllers.png)

### Ton

Wohin der Ton geht, seine Lautstärke und die eigenen Töne der Konsole.

### Bildschirm

Der Bildschirm, den die Konsole nutzt, wenn es mehrere gibt, seine Auflösung, seine Bildwiederholrate und seine
Helligkeit. Eine Änderung fragt, ob du sie behalten willst: Ohne Antwort kehrt die vorherige Einstellung zurück.

![Bildschirm.](user-guide-settings/04-display.png)

### Darstellung

Die Farbpalette, die Textgröße, die in den Hinweisen gezeichneten Tasten (Xbox, PlayStation, Nintendo oder automatisch)
und weniger Animationen.

![Darstellung.](user-guide-settings/05-appearance.png)

### Sprache

Die Sprache der Konsole, das Tastaturlayout, die Zeitzone sowie Datum und Uhrzeit.

### Speicher

Die Laufwerke der Konsole und **Für Spiele vorbereiten** (Kapitel „Laufwerke und USB-Sticks“).

### System

Die Version von OwneetOS, die Updates (Kapitel „Updates“), die Ein/Aus-Optionen, die Windows-Spiele sowie die Mitwirkenden
und Lizenzen.

### Erweitert

Die Dateiverwaltung und **Laufwerk sicher entfernen** (Kapitel „Laufwerke und USB-Sticks“).

## Updates

### OwneetOS aktualisieren

Die Konsole sucht selbst nach Updates und sagt es dir; du installierst sie unter Einstellungen → System, wann du willst:
**Herunterladen und installieren**, dann **Jetzt neu starten**. **Neuigkeiten** sagt dir, was sich ändert.

![Ein Update ist verfügbar.](system-update/03-available.png)

### Wenn ein Update nicht funktioniert

Wenn die Konsole nach einem Update nicht richtig startet, kehrt sie von selbst zur vorherigen Version zurück und sagt es
dir.

### Zurückkehren

**Zur vorherigen Version zurückkehren** bringt die Version zurück, die du vor dem letzten Update hattest. Mit **Andere
Versionen** kannst du zu jeder veröffentlichten Version zurückkehren. Deine Spiele, Spielstände und Profile bleiben, wie
sie sind: Sie gehen nicht zurück.

![Eine andere Version wählen.](system-update-versions/03-list.png)

## Probleme und Antworten

### Der Stick ist nicht im Bootmenü

Probiere einen anderen USB-Anschluss (bei Desktop-PCs einen auf der Rückseite); schalte in den Firmware-Einstellungen Fast
Boot aus und stelle Legacy / CSM auf UEFI um; als letzte Möglichkeit schreibe den Stick neu.

### Eine Meldung zu Secure Boot oder einer Sicherheitsverletzung

Secure Boot ist noch an: Schalte es in den Firmware-Einstellungen aus (Kapitel „OwneetOS installieren“).

### Der PC startet direkt Windows

Drücke die Taste früher und öfter, oder nutze den erweiterten Start von Windows.

### Ein schwarzer Bildschirm nach dem Logo

Bei einem Desktop-PC mit Grafikkarte schließe den Bildschirm an die Karte an, nicht an die Hauptplatine; dann warte eine
Minute.

### Der Installer zeigt meine Festplatte nicht

Er zeigt nur die internen Festplatten des PCs ab 32 GB: nie USB-Laufwerke.

### Etwas anderes

Sag es uns auf GitHub: github.com/fancy-dino/OwneetOS/issues.
