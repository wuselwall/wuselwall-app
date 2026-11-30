# Anmelden und verbinden

Beim allerersten Start fragt die App, mit welchem Server sie sich verbinden soll ([App installieren](/guide/install#beim-ersten-start-welcher-server)). Danach geht es hier weiter.

Auf dem Startbildschirm beginnt alles. Du meldest dich mit deinem Konto an, trittst einer Familie per **Einladung** bei oder verbindest ein **geteiltes Gerät**.

## Welcher Weg passt zu dir?

| Du möchtest … | So geht es weiter |
|---|---|
| Eure erste Familie auf einem neuen Server anlegen | Zuerst den [Einrichtungsschlüssel](#einrichtungsschluessel) verwenden, dann anmelden und die Familie anlegen |
| Mit einer Einladung dazukommen | [Einer Familie beitreten](#_3-einer-familie-beitreten); keine zweite Familie anlegen |
| Dein Konto auf einem weiteren eigenen Handy nutzen | [Anmelden](#_1-anmelden) mit demselben Konto |
| Ein Tablet für alle oder die Küchenwand verbinden | [Geteiltes Gerät verbinden](#_4-familien-tablet-oder-wanddisplay-verbinden); ein Elternteil bestätigt auf dem eigenen Handy |

Einrichtungsschlüssel, E-Mail-Code und Einladungscode haben verschiedene Aufgaben. Verwende jeweils den Code, nach dem die aktuelle Seite fragt.

Bist du offline, erklärt die Startseite, dass Anmeldung, Einladungen und das Verbinden
geteilter Geräte eine Internetverbindung brauchen. Diese Wege werden wieder verfügbar,
sobald du online bist.

<Shot name="setup-start" alt="Startbildschirm von WuselWall" />

Unten öffnet **Datenschutz** die Datenschutzerklärung in deinem Browser. Ohne Verbindung
ist der Link deaktiviert; die Erklärung ist nicht in der App gespeichert.

Der Startbildschirm hat drei Wege:

- **Anmelden oder Konto erstellen**: für dich als Erwachsene:r, auf deinem eigenen Handy, egal ob du schon ein Konto hast oder nicht.
- **Ich habe einen Einladungscode**: du wurdest von einer Familie eingeladen.
- **Familien-Tablet oder Wanddisplay verbinden**: für ein Gerät, das allen gehört. Es wird von einem Elternteil auf dessen Handy freigegeben.

## Der Einrichtungsschlüssel: ein Server ohne Familie {#einrichtungsschluessel}

Ein frisch installierter Server hat noch keine Familie. Wer ihn installiert hat, hat den
**Einrichtungsschlüssel**: Die Installation zeigt ihn an, und der Einrichtungslink oder
QR-Code enthält ihn. Der Startbildschirm eines solchen Servers sagt das und bietet
**Ich habe den Einrichtungsschlüssel** an; der Einrichtungslink öffnet direkt
**Server einrichten**. Die Schaltfläche darunter heißt dann nur **Anmelden**, für Konten,
die es schon gibt.

Dort gibst du neben dem Schlüssel deine E-Mail-Adresse ein. WuselWall prüft den Schlüssel
beim Server und kündigt deine Adresse damit an: Bis die Familie besteht, legt der Server
nur für diese Adresse ein Konto an, und alle anderen erfahren, dass der Server noch keine
Familie hat. Dann folgt der Code aus deiner E-Mail — oder ein Passwort auf einem Server ohne
E-Mail — und **Neue Familie** fragt nach keinem Schlüssel mehr. Niemand tippt den Schlüssel
ein zweites Mal; wer den Server betreibt, erzeugt mit `./wuselwall setup-token` einen neuen,
solange es keine Familie gibt.

<Shot name="setup-claim" alt="Server einrichten mit Einrichtungsschlüssel und E-Mail-Adresse" />

## 1. Anmelden

### Mit E-Mail vom Server

Tippe auf **Anmelden oder Konto erstellen**, gib eine gültige E-Mail-Adresse ein und tippe auf **Code senden**. **Du brauchst vorher kein Konto:** Die Schritte sind in beiden Fällen gleich. Ist die Adresse neu, erstellt der Code dein Konto; gibt es schon ein Konto, meldet dich der Code an. Die App prüft das Feld, bevor sie etwas sendet. WuselWall schickt dir einen **6-stelligen Code**. Er gilt **10 Minuten**. Gib ihn ein, dann bist du drin. Kommt er nicht an, schau im Spam-Ordner nach oder tippe auf **Erneut senden**; einen neuen Code gibt es frühestens nach einer Minute.

Lass die Seite mit dem Codefeld geöffnet und übertrage den Code aus der E-Mail dorthin.
Du brauchst keinen Anmeldelink und keine zweite Anmeldung. Der E-Mail-Code bestätigt
deine Adresse; er ist etwas anderes als der Einrichtungsschlüssel für einen neuen Server.

<Shot name="setup-sign-in" alt="Anmeldung mit E-Mail" />

Lieber mit Passwort? Tippe auf **Mit Passwort anmelden**. Das ist für ein Konto, das schon ein Passwort hat; hat deins noch keins oder hast du es vergessen, nimm den Code. Gib deine E-Mail-Adresse und dein Passwort ein und tippe auf **Anmelden**; beide Felder werden vor der Anmeldung geprüft. Das Passwort legst du unter **Einstellungen → Konto & Sicherheit → Anmeldung** fest, mindestens 10 Zeichen. Der Code per E-Mail bleibt möglich, solange euer Server E-Mail verschickt.

Beim allerersten Mal fragt WuselWall einmal, wie du dich künftig anmelden möchtest: mit dem **Code per E-Mail** (nichts zu merken) oder mit einem **Passwort**.

Ist die **Zwei-Faktor-Anmeldung** eingeschaltet, kommt danach noch der 6-stellige Code aus deiner Authenticator-App (siehe [Sicherheit](/settings/security)).

### Auf einem Server ohne E-Mail {#ohne-e-mail}

Manche Familienserver verschicken keine Mails ([E-Mail](/server/email)). Dann öffnet **Anmelden oder Konto erstellen** mit **Neues Konto**: Gib deine Adresse und ein Passwort mit mindestens 10 Zeichen ein und tippe auf **Konto erstellen**. Es gibt keinen Code und keine Bestätigungsmail. Du hast schon ein Konto? Tippe auf **Anmelden**. Hast du dein Passwort vergessen, tippst du auf **Passwort vergessen?** und bittest einen Elternteil deiner Familie um einen Code ([Passwort zurücksetzen](/settings/members-devices#passwort-zuruecksetzen)). Solange ein solcher Server noch keine Familie hat, bietet er nur **Anmelden** an; **Neues Konto** kommt, sobald du den [Einrichtungsschlüssel](#einrichtungsschluessel) eingegeben hast.

## 2. Neue Familie anlegen

Wenn dein Konto noch zu keiner Familie gehört, öffnet WuselWall **Neue Familie**. Das machst du einmal, auf deinem eigenen Handy:

1. **Familienname**, zum Beispiel „Becker“.
2. **Dein Name** und **Deine Farbe**. Die Farbe erscheint überall da, wo du etwas angelegt hast.
3. Optional **Mit Beispielen starten**: ein paar Aufgaben und Belohnungen, die ihr einfach ändern oder löschen könnt.
4. Den **Einrichtungsschlüssel**, falls euer Server einen verlangt und du ihn nicht schon vor der Anmeldung eingegeben hast ([Der Einrichtungsschlüssel](#einrichtungsschluessel)). Er stammt aus der Serverinstallation oder von der Person, die euren Server betreibt — nicht aus der Anmelde-E-Mail.

Hast du den Einrichtungslink oder QR-Code aus der Serverinstallation geöffnet oder den
Schlüssel unter **Ich habe den Einrichtungsschlüssel** eingegeben, hat WuselWall deine
Adresse damit schon vor der Anmeldung angekündigt. Du musst ihn unter **Neue Familie**
nicht erneut eingeben. Behandle den Einrichtungslink wie einen Schlüssel und teile ihn nur
mit der Person, die eure Familie anlegt.

<Shot name="new-family" alt="Formular „Neue Familie“" />

Wenn du die App hier schließt, bleiben Familienname, dein Name, deine Farbe und die Wahl der Beispiele auf diesem Gerät gespeichert. Beim nächsten Start mit demselben Konto und Server geht es hier weiter. Nach dem Anlegen der Familie, beim Abmelden oder beim Wechsel zu einer Einladung wird der Entwurf gelöscht. Ein hier eingetippter Einrichtungsschlüssel wird nicht im Entwurf gespeichert.

Bleibt die App nach dem Anlegen länger als 15 Sekunden stehen, zeigt sie einen Hinweis.
Du kannst dann **Ich wurde eingeladen** wählen oder dich **abmelden**. **Familie anlegen**
bleibt gesperrt, damit nicht versehentlich eine zweite Familie entsteht. Kommt die
Bestätigung später, geht die App von selbst weiter.

Tippe auf **Familie anlegen**. Dann kommt die Seite **Wer gehört noch zu euch?**: Trage Kinder und weitere Erwachsene mit Namen ein, damit sie in den Listen auftauchen. Erwachsene kannst du auch später einladen; mit **Überspringen** geht es sofort weiter.

Danach fragt WuselWall einmal: **Was soll WuselWall für euch tun?** Jede Funktion der App steht als Kachel da, mit ihrem Namen und einem Satz dazu. Ausgewählt ist, was euer Server für eine neue Familie einschaltet, normalerweise alles. Tippe auf eine Kachel, um sie ab- oder wieder anzuwählen, und dann auf **Weiter**. Was du abwählst, verschwindet aus der App; gelöscht wird nichts, auch nicht die Beispiele, die schon angelegt sind. Lässt du alles, wie es ist, ändert **Weiter** nichts. Ändern könnt ihr das jederzeit unter [Einstellungen → Familie → Funktionen](/settings/household#functions).

<Shot name="functions-choice" alt="Was soll WuselWall für euch tun? Die Funktionen als Kacheln, alle ausgewählt" />

Diese Seite kommt nur einmal und nur auf dem Handy, auf dem die Familie angelegt wurde. Wer per Einladung dazukommt, ein verbundenes Gerät und eine Familie, die WuselWall schon nutzt, sehen sie nie. Schließt du die App vorher, kommt sie beim nächsten Start noch einmal. Klappt das Speichern nicht, versuchst du es nochmal oder gehst mit **Trotzdem weiter** weiter. Ein Server, der die Funktionen noch nicht kennt, lässt die Seite aus.

Dieses Handy wird dabei das **persönliche Handy** von dir. Es bekommt automatisch einen Namen wie „Thomas’ iPhone“, den du unter **Einstellungen → Geräte** ändern kannst. Danach öffnet sich der Tab **Heute**.

## 3. Einer Familie beitreten

Wurdest du von einer Familie eingeladen, bekommst du einen **Link**, einen **QR-Code** oder einen **Code**. Der Link und der QR-Code enthalten auch den **Server** eurer Familie. Ist WuselWall schon auf deinem Handy, öffnet der Link direkt die App: Du musst weder einen Server auswählen noch etwas eingeben. Ist die App noch mit keinem Server verbunden, zeigt sie zuerst die Adresse des Servers aus dem Link und fragt, ob sie sich damit verbinden soll ([Beim ersten Start](/guide/install#beim-ersten-start-welcher-server)). Ist die App noch nicht installiert, zeigt der Link eine Seite mit den Stores; installiere die App und öffne den Link danach noch einmal.

Hast du nur den Code bekommen, gibst du ihn in der App ein:

1. Auf dem Startbildschirm **Ich habe einen Einladungscode** antippen. Fragt die App noch nach dem Server, gibst du Code und Server zusammen ein, etwa `K7QM3XRP@familie.example.org`; den Server nennt dir die Nachricht der Einladung.
2. Den Code oder den ganzen Link einfügen, dann **Einladung prüfen**.
3. WuselWall zeigt dir, wozu du eingeladen bist: **Du bist ‹Name› in ‹Familie›**. Dein Name und deine Farbe kannst du hier anpassen. Mit **Beitreten** gehörst du dazu.

Hat die Familie deine E-Mail-Adresse eingetragen und hast du sie mit dem Code per E-Mail bestätigt, zeigt WuselWall die Einladung nach der Anmeldung von selbst. Auf einem Server ohne E-Mail verwendest du stattdessen den Einladungslink, den QR-Code oder den Einladungscode. Einladungen gelten **7 Tage** und funktionieren **einmal**; wie man sie verschickt, steht unter [Mitglieder und Geräte](/settings/members-devices#erwachsene-person-einladen).

Ein Konto gehört zu genau **einer** Familie. Öffnest du eine Einladung, während du schon in einer Familie bist, zeigt WuselWall **Du bist schon in ‹Familie›** und, wer dich wohin eingeladen hat. **Familie verlassen** führt dich mit einer Rückfrage durch das Verlassen; danach geht es direkt mit der Einladung weiter. **Abbrechen** lässt alles, wie es ist. Ist die Einladung für die Familie, in der du schon bist, sagt WuselWall nur, dass du schon dabei bist.

## 4. Familien-Tablet oder Wanddisplay verbinden

So kommen das **Wanddisplay** in der Küche, ein **Kinder-Tablet** oder ein **Tablet für alle** in den Haushalt. Du brauchst dafür keinen Code abzutippen, nur kurz dein Handy. Der QR-Code des neuen Geräts nennt auch den Server; öffnest du ihn mit der Kamera deines Handys, startet WuselWall direkt bei der Bestätigung:

1. Auf dem neuen Gerät tippst du auf **Familien-Tablet oder Wanddisplay verbinden**. Es zeigt einen **QR-Code** und einen Code.
2. Auf deinem Handy öffnest du **Einstellungen → Geräte → Gerät verbinden**. Du kannst den Code auch aus der Karte **Erste Schritte** auf dem Tab Heute starten.
3. Scanne den QR-Code oder tippe den Code ab und tippe auf **Weiter**. Beim Tippen erscheinen die Buchstaben automatisch groß und der Bindestrich wird eingefügt. Du kannst den Code klein und ohne Bindestrich eingeben.
4. Wähle die Art des Geräts: **Wanddisplay**, **Kinder-Tablet**, **Tablet für alle** oder **Handy eines Kindes**. Bei einem Kinderhandy wählst du das Kind. Gib dem Gerät einen Namen und tippe auf **Verbinden**.
5. Beim allerersten Mal legst du die **Eltern-PIN** fest. Sie bestätigt Änderungen auf geteilten Geräten (siehe [Wer bist du?](/guide/who-are-you)).

<Shot name="pair-device" alt="Neues Gerät zeigt QR-Code und Code" />

<Shot name="pair-approve" alt="Handy eines Erwachsenen: Gerät prüfen und verbinden" />

Danach ist das neue Gerät fertig. Das Wanddisplay zeigt einmal eine kurze Checkliste, damit es dauerhaft läuft (siehe [Wandanzeige](/guide/wall)). Der Code gilt **10 Minuten** und nur **einmal**. Stimmt er nicht, fange auf dem neuen Gerät noch einmal an.

::: tip Ältere Geräte
Hat ein Gerät noch eine ältere Version von WuselWall, nimmt es den alten Code an: unter **Einstellungen → Erweitert → Geräte** tippst du dafür auf **Code für ein älteres Gerät erzeugen**. Diese Möglichkeit bleibt, solange unterstützte ältere App-Versionen sie noch brauchen.
:::
