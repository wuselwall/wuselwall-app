# Fotos

Mit den Fotos zeigt WuselWall **eure eigenen Bilder aus eurer eigenen Fotobibliothek**: als Diashow auf der Wandanzeige, wenn niemand sie braucht, als Erinnerungen an diesen Tag („Vor 1 Jahr“) auf **Heute** und bei den Kindern, und auf der Seite einer [Reise](/trips/#photos). Ein paar Wochen nach einer Reise erscheinen die Bilder der Reise auch bei den Erinnerungen.

**WuselWall zeigt die Bilder nur.** Es speichert keine Kopie, gibt nichts weiter und ändert nichts in eurer Bibliothek: nichts hochladen, nichts löschen, nichts teilen.

Die Fotos sind am Anfang **aus**. Eine Bibliothek verbindet ihr in zwei Schritten (siehe [Einschalten](#switch-on) und [Immich verbinden](#immich)).

<Shot name="photos-memories" alt="Heute mit der Karte Erinnerungen: kleine Bilder von diesem Tag aus früheren Jahren" />

## Einschalten {#switch-on}

1. Eltern schalten **Fotos** unter **Einstellungen → Familie → Funktionen** ein (siehe [Funktionen ein- und ausschalten](/settings/household#functions)).
2. Dann erscheint in den Einstellungen die Gruppe **Fotos**. Dort verbindet ihr die Fotobibliothek.

Schaltet ihr die Fotos wieder aus, verschwinden sie überall in der App; gelöscht wird nichts. Eure Angaben zur Bibliothek bleiben gespeichert.

<Shot name="photos-settings" alt="Die Einstellungen-Gruppe Fotos mit der verbundenen Fotobibliothek Immich, dem Album und den Schaltern für Diashow und Erinnerungen" />

## Die Fotobibliothek verbinden {#immich}

Bisher geht das mit **Immich**, einer Fotoverwaltung, die ihr selbst betreibt. Weitere Bibliotheken sind geplant: geteilte Alben von OneDrive und iCloud. Google Fotos erlaubt es leider nicht, fremden Apps den Zugriff zu geben.

**Das braucht ihr vorher:** Euer Immich muss **aus dem Internet erreichbar** sein, mit einer Adresse, die mit `https://` beginnt. Ein Immich, das nur im Heimnetz erreichbar ist, geht nicht: Euer WuselWall-Server fragt es, und er kommt nur an öffentliche Adressen.

### 1. In Immich einen Schlüssel erstellen

Öffne Immich im Browser und gehe zu **Kontoeinstellungen → API-Schlüssel**. Erstelle einen neuen Schlüssel, gib ihm einen Namen wie „WuselWall“ und wähle genau diese drei Berechtigungen:

- `asset.read`
- `asset.view`
- `album.read`

Kopiere den Schlüssel gleich: Immich zeigt ihn nur einmal.

### 2. In WuselWall verbinden

Öffne **Einstellungen → Fotos** und trage ein:

- **Adresse**: die Adresse eures Immich, mit `https://` am Anfang
- **API-Schlüssel**: der Schlüssel aus Immich

Tippe auf **Verbinden** und dann auf **Testen**.

- **Funktioniert**: Alles stimmt. Die Karte zeigt **Verbunden**.
- **Adresse abgelehnt**: Die Adresse ist nicht brauchbar. Sie muss mit `https://` beginnen und aus dem Internet erreichbar sein. Eine Adresse nur fürs Heimnetz nimmt WuselWall nicht an. Kopiere sie am besten aus der Adresszeile des Browsers, in dem Immich bei dir von außen läuft.
- **Schlüssel abgelehnt**: Immich kennt den Schlüssel nicht, oder ihm fehlt eine der drei Berechtigungen. Erstelle in Immich einen neuen Schlüssel mit allen dreien und trage ihn ein.
- **Nicht erreichbar**: Euer Server kommt nicht bis zu Immich. Läuft es? Stimmt die Adresse? Ist Immich wirklich aus dem Internet erreichbar? Probiere die Adresse auf einem Handy im Mobilfunknetz, nicht im WLAN.
- **Unerwartete Antwort**: Unter der Adresse antwortet etwas, aber nicht wie Immich. Meist steht ein anderer Dienst davor, oder die Adresse zeigt nicht auf Immich selbst. Prüfe die Adresse; Immich öffnet unter ihr seine Anmeldeseite.

Den Schlüssel liest nie wieder jemand aus: Die Seite zeigt später nur seine letzten Zeichen (**Schlüssel …1234**).

**Das können nur Eltern.** Andere Erwachsene sehen, ob eine Bibliothek **Verbunden** ist, mehr nicht. **Trennen** beendet alles auf einmal: Die Fotos verschwinden aus der App, und euer Server fragt die Bibliothek nicht mehr. In Immich könnt ihr den Schlüssel zusätzlich löschen.

## Welche Bilder? {#album}

Unter **Album** wählst du **Alle Fotos** oder ein einzelnes Album eurer Bibliothek.

::: warning Wählt ein Album für die Wand
**Alle in der Familie sehen diese Fotos**, die Kinder, die Wandanzeige und damit auch Besuch in der Küche. Bei **Alle Fotos** kann ein Bild auftauchen, das nicht für alle gedacht ist. Legt in Immich lieber ein Album an, das ihr für die Wand zusammenstellt, und wählt es hier. Videos, Bilder im Papierkorb und archivierte Bilder zeigt WuselWall nie.
:::

## Die Schalter {#switches}

In der Gruppe **Fotos** stehen:

- **Diashow an der Wand**: ob die Wandanzeige Bilder zeigt, wenn niemand sie braucht (am Anfang an)
- **Erinnerungen**: ob die Bilder von diesem Tag aus früheren Jahren auf **Heute** und bei den Kindern erscheinen (am Anfang an)

In der Ansicht **Erweitert** (oben rechts) kommen zwei dazu:

- **Beginnt nach**: nach wie vielen Minuten ohne Berührung die Diashow beginnt, von 2 bis 60 Minuten (am Anfang 5)
- **Fotos nach einer Reise**: wie viele Wochen nach einer Reise ihre Bilder bei den Erinnerungen erscheinen, von 1 bis 12 Wochen, oder **Aus** (am Anfang 4 Wochen)

## Die Diashow an der Wand {#slideshow}

Auf der Wandanzeige und auf einem gemeinsamen Tablet mit der Familienansicht beginnt die Diashow, wenn die eingestellten Minuten lang niemand den Bildschirm berührt hat. Nachts beginnt sie nicht, und wenn gerade ein Termin oder ein Blatt geöffnet ist, auch nicht.

- Alle 20 Sekunden kommt ein neues Bild, weich überblendet.
- Das Bild wird **nie beschnitten**: Es steht ganz auf dem Bildschirm, auf dunklem Grund.
- Unten stehen die Überschrift („Vor 3 Jahren“, der Name einer Reise) mit dem Datum des Bildes, und die Uhrzeit.
- **Eine Berührung** beendet die Diashow, und die Woche ist wieder da. Die Berührung bedient nichts darunter.

Zuerst kommen die Bilder dieses Tages und der letzten Reise, danach zufällige Bilder aus eurer Bibliothek. Lässt sich ein Bild nicht laden, kommt das nächste. Antwortet die Bibliothek gar nicht, endet die Diashow und beginnt nach der nächsten Wartezeit von Neuem.

<Shot name="photos-wall" alt="Die Wandanzeige als Diashow: ein Bild ganz auf dem Bildschirm, darunter die Überschrift mit Datum und die Uhrzeit" wide />

Mehr zur Wand: [Wandbildschirm und Kinder](/guide/wall#photos).

## Erinnerungen {#memories}

Bilder, die an diesem Tag in früheren Jahren entstanden sind, bilden je Jahr eine Gruppe: **Vor 1 Jahr**, **Vor 5 Jahren**. Es sind höchstens 12 Bilder je Jahr, bis zu 15 Jahre zurück. Auf **Heute** und auf dem Startbildschirm der Kinder zeigt die Karte **Erinnerungen** ein paar kleine Bilder. Ein Tipp öffnet sie groß: Seitwärts wischen zeigt das nächste Bild, mit dem Knopf zum Schließen gehst du zurück. Es lässt sich nichts teilen, herunterladen oder löschen.

Gibt es für den Tag nichts, steht keine Karte da.

Haben die Eltern **Fotos nach einer Reise** eingestellt, gehören die Bilder einer Reise noch so viele Wochen nach ihrem Ende zu den Erinnerungen, auf **Heute**, bei den Kindern und in der Diashow. Die Bilder der Reise zeigt auch ihre eigene Seite (siehe [Reisen](/trips/#photos)).

## Was mit euren Bildern passiert {#privacy}

- **Nur euer Server spricht mit eurer Bibliothek.** Handys und Wandanzeige bekommen die Bilder von eurem Server, nie direkt aus der Bibliothek.
- Die Bibliothek sieht die Internetadresse eures Servers und was gefragt wird: ein Datum oder ein Album. **Nichts darüber, wer fragt**: keine Namen, kein Gerät, kein Konto.
- **WuselWall speichert keine Kopie.** Ein Bild liegt nur kurz im Arbeitsspeicher der App, wenn es gerade gezeigt wird.
- Der API-Schlüssel steht nur auf eurem Server. Kein Gerät kann ihn auslesen, auch nicht eures.
- WuselWall ändert nie etwas in der Bibliothek. Der Schlüssel darf nur lesen und anschauen.
