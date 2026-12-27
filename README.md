# Deck UI 0.15.0: aufgeräumtes Controller-UI

Ein Mod für das Original-UI. Alle Einstellungen stehen im Charaktermenü unter dem Reiter **Optionen**
(ganz mit dem Controller: A auf - / + ändert einen Wert). Ganz oben dort stehen **Gesamtgröße**,
**Deckkraft** und **Randfarbe** für alle Teile auf einmal. Jeder Teil lässt sich außerdem in den Einstellungen von Deck UI
(Mods-Fenster > Deck UI > Settings) einzeln abschalten und verschieben.

## Installieren / aktualisieren

**Ab 0.14.1 im Spiel:** Gibt es eine neue Version, meldet Aura das beim Start. Dann im Mods-Fenster
(L3 + R3, *Spiel > Mods*) in der Zeile **Deck UI ... ist verfügbar** auf **Aktualisieren** (nicht das
obere Aktualisieren neben *Speichern*, das lädt nur die Liste neu) und das Spiel neu starten. Einstellungen
bleiben.
Dafür braucht das Gerät Internet.

**Von Hand (beim ersten Mal, oder von einer Version vor 0.14.1):**

1. Im `mods`-Ordner des Spiels die Datei **`deck-ui.zip`** durch die
   [neueste](https://github.com/Zerbith/aura-deck-ui/releases/latest/download/deck-ui.zip) ersetzen.
   Nicht entpacken und den Namen gleich lassen: daran hängen eure Einstellungen.
2. Alte Ordner **`deck-ui`** und **`schnellzauber`** löschen, falls vorhanden (sonst läuft es doppelt).
3. Spiel neu starten. Beim ersten Mal im Mods-Fenster (L3 + R3, *Spiel > Mods*) Deck UI einschalten.
4. Beim Umstieg von 0.7.x einmal pro Deck Steam-Layout und L2 / R2 zurückstellen:
   ANLEITUNG-SCHNELLZAUBER.md, Schritt 1.

## Was es macht

| Teil | |
|---|---|
| **Charaktermenü** | Die Menütaste öffnet ein Fenster mit Reitern: Ausrüstung, Zauber, Data Drain, Items, Status, Quests, Gruppe, Optionen. Steuerkreuz bewegt, **L1 / R1** wechselt den Reiter, **A** wählt, **B** geht zurück und schließt. "Spielmenu" unten öffnet das Originalmenü. |
| **Ausrüstung** | Alle 5 Plätze auf einer Seite. Platz markieren zeigt die Werte, **A** öffnet die passenden Teile aus der Tasche mit Urteil (**besser**, **etwa gleich**, **schlechter**), allen Unterschieden und den Zaubern, die du gewinnst oder verlierst; **A** zieht an. Oben zwischen Gruppenmitgliedern wechseln (fremde nur Anzeige). |
| **Ausrüstungs-Sets** | Unten im Reiter Ausrüstung: **Set 1** und **Set 2** speichern, was Kite gerade trägt. Draußen und im Kampf wechselt **L2 halten + L1** zu Set 1, **R2 halten + R1** zu Set 2. Jeder Druck legt ein Teil an, die Waffe zuerst. Kostet das Set einen Zauber, warnt der erste Druck nur. |
| **Zauber** | Alle Zauber nach Art. **A** wirkt (Heilzauber fragen nach dem Ziel). Ganz oben **Schnellleiste belegen**: Taste wählen (z. B. L2 + A), dann Zauber oder Item, nur mit Steuerkreuz und A. Alternativ markieren und **L2 + Taste** drücken. Belegte Zauber zeigen ihre Taste. |
| **Items** | Benutzbare Items, **A** benutzt (Heilitems fragen nach dem Ziel). Ganz oben **Schlüsselgegenstände** (ansehen und benutzen) und **Zuletzt erhalten** (alles, was seit dem Spielstart dazukam). |
| **Status / Quests** | Werte und Ausrüstung der Gruppe; alle Quests, **A** klappt eine auf. |
| **Gruppe** | Deine Gruppe und alle Spieler online. Spieler wählen: **Handeln**, **Einladen**, **Aus der Gruppe nehmen** (nur was gerade geht). Antworten erscheinen links als Meldung. |
| **Handel** | Eigenes Tauschfenster. Rechts neben jedem Angebot steht, ob es besser ist als das, was du trägst. Markieren zeigt alle Unterschiede für jeden in der Gruppe. **A** wählt das Teil, dann eigene Sachen dazulegen (A: eins mehr), bis der Balken grün ist, und zweimal A auf **Tauschen**. „Original-Tausch“ unten zeigt die Listen des Spiels. |
| **Data Drain** | Eigener Reiter: Kites Virus-Infektion von 0 bis 100 % und seine Data-Drain-Skills zum Belegen. |
| **Chaos Gate** | Am Gate ein Fenster mit **Gebietssuche**: Levelbereich mit - / + und Element wählen (A hakt Elemente an), dann die passenden Gebiete aus den Wörtern, die ihr **schon kennt**. Gebiet wählen zeigt Level, Element und Gegner (grün: wogegen sie schwach sind), dann **Warpen**. Außerdem Reiter **Verlauf**, **Story** und **Server**. „Original-Gate“ unten öffnet das Gate des Spiels (Neues Schlüsselwort, Zufall). |
| **Dialoge** | Großes, gut lesbares Fenster für Gespräche, Hinweise und Fragen, auch in Zwischensequenzen. Text, Zeilen und Seiten sind die des Spiels. **A** geht weiter, bei Fragen wählt das Steuerkreuz. Schriftgröße und Schalter: Reiter Optionen, "Dialoge". |
| **Schnellzauber-Leiste** | Bis zu 16 Belegungen (Zauber und Items) auf L2 und R2, je zwei Rauten; im Kampf **L2/R2 + Taste** wirkt sofort. Einrichtung: ANLEITUNG-SCHNELLZAUBER.md. |
| **Laden** | Beim Ausrüstungshändler rechts: was das markierte Teil für jeden in der Gruppe ändert, und alle Verbesserungen im Laden. |
| **Beute** | Beim Würfeln oben: passt die Beute zu wem, ist sie besser. Wahlweise automatisch Need, Greed oder Pass. |
| **Quest-Tracker** | Rechts direkt unter der Minimap: Story und Nebenquests mit den nächsten Schritten. An/aus mit **F9** (in Steam z. B. auf eine Rückentaste legen) oder im Reiter Quests ganz oben. Nur in Stadt, Feld und Dungeon, nicht in Szenen. |
| **Gruppenanzeige** | Schmale Zeilen links statt der großen Leiste unten, mit HP/SP und Zuständen. An Kites Gesicht steht seine Virus-Infektion in Prozent. |
| **Ziel** | Oben mittig: HP, wogegen der Gegner schwach ist (Zauber dieses Elements leuchten in der Schnellleiste), Protect Break mit Restzeit, "DATA DRAIN!". |
| **Auto-Angriff** | Angriffstaste **gedrückt halten**. Das macht Aura selbst: Overlay (L3 + R3) > **Spiel** > **Auto-Angriff** auf **Halten**. |
| **Erhaltene Items** | Alles Neue erscheint groß mit Symbol und Namen, bei Ausrüstung auch, ob es für dich besser ist. Dauer und Schalter: Reiter Optionen, "Erhaltene Gegenstände". |
| **Meldungen** | Kurze Hinweise links über der Gruppe: Level-Ups, Antworten auf Einladungen, Schnellzauber. Ein kleines **AUTO**-Schild unten rechts, solange Auto-Attack läuft. |
| **Minimap** | Mitspieler als grüne (Gruppe) und blaue (andere Spieler) Punkte mit Namen. Liegt jemand außerhalb, steht der Punkt am Rand in seiner Richtung. |

## Neu in 0.15.0

- **Ehrlicheres Urteil über Ausrüstung:** Angriff, Abwehr, Treffer und Ausweichen zählen so, wie sie in der Schadensformel des Spiels wirken. Elementwerte machen dort kaum etwas aus, stehen darum blass da und kippen das Urteil nie. Es bleibt eine Schätzung.
- **Zauber im Vergleich:** „neu“ und „weg“ zeigen, was ein Teil bringt und kostet. In diesem Spiel kommen Zauber von der Ausrüstung, das ist oft wichtiger als ein paar Punkte.
- **Schwäche des Gegners** in der Zielanzeige, z. B. „schwach gegen Feuer“. Ein Zauber dieses Elements kann doppelten Schaden machen und leuchtet in der Schnellleiste, wenn du genug SP hast. 46 Gegnerarten der niedrigen Level sind schon dabei; weitere merkt sich die Mod, sobald sie in der Gebietssuche am Chaos Gate auftauchen. Steht nichts da, ist die Schwäche noch unbekannt oder es gibt keine. Abschalten: Optionen, "Zielanzeige".
- **Zwei Ausrüstungs-Sets** mit **L2 + L1** und **R2 + R1** (siehe Tabelle). Das Spiel erlaubt eine Handlung je Druck, ein ganzes Set braucht also bis zu fünf Drücke. Die Tasten sind erst belegt, wenn ein Set gespeichert ist. Abschalten: Optionen, "Ausrüstungs-Sets".

## Neu in 0.14.2

- Die **Zielsperre auf R3** ist wieder draußen (auch L2 + L1). Die Zielanzeige oben bleibt.

## Neu in 0.14.1

- **Aktualisieren im Spiel:** Deck UI sagt Aura jetzt, wo neue Versionen liegen. Siehe oben, "Installieren / aktualisieren".

## Neu in 0.14.0

- **Handeln mit Mitspielern geht wieder.** Bisher stand immer "gerade beschäftigt", weil das offene Menü selbst den Handel sperrte. Jetzt schließt sich das Menü, und ein kleines Fenster fragt: **Jetzt anfragen**. Ihr müsst in derselben Gruppe und am selben Ort sein. Wer gefragt wird, wartet auf das Angebot und bestätigt es mit OK; B lehnt ab.
- **Beute gut sichtbar:** große Karte mit Symbol und Namen, bei Ausrüstung mit Vergleich. Sie richtet sich nach deiner Tasche und soll deshalb auch Statuen, gewonnene Würfe und Data Drain zeigen. Käufe und Tausch zeigt sie nicht.
- **Zuletzt erhalten** und **Schlüsselgegenstände** stehen oben im Reiter Items.
- **L2 (Ego-Sicht)** und **R2 (Kamera zurücksetzen)** lassen sich einzeln abschalten: Reiter Optionen, "Schnellzauber". L2 / R2 + Taste geht weiter.
- Nach dem Wechsel von Reiter oder Seite ist gleich die erste Zeile markiert, nicht mehr die Fußzeile.

## Neu in 0.13.1

- **Empfohlenes Level** fehlte bei Mitreisenden: Bisher lernte es nur, wer selbst am Chaos Gate stand. Jetzt lernt es die Mod auch beim Betreten des Gebiets. Eine Quest mit noch unbekannten Wörtern hält die anderen nicht mehr auf. Fehlt das Level noch, steht in der Stadt "Level: am Chaos Gate ablesen".
- Das Level steht neben dem Quest-Titel, wenn es passt. In Feldern und Dungeons ragt der Tracker nicht mehr in die Schnellleiste.
- **Laden**: Der Vergleich verdeckt beim Kaufen nicht mehr die Stückzahl.
- **Dialoge**: Hinweise lassen Platz für die Auswahl darunter und für den Pfeil.

## Neu in 0.13.0

- **Dialogfenster:** größere, kräftige Schrift auf fast deckendem Grund, Name des Sprechers als Schild, bei Figuren aus deiner Gruppe mit Gesicht.
- Passt eine Zeile nicht, wird das Fenster breiter und erst danach die Schrift kleiner. Abgeschnitten wird nichts.
- Kites Gedanken (weiße Zeilen auf Schwarz) und die Sprechblasen über den Köpfen bleiben im Original.

## Neu in 0.12.0

- **Data Drain auf der Schnellleiste:** im Reiter Zauber (ganz hinten in der Liste) oder über „Schnellleiste belegen“ auf eine Taste legen. Auslösen im Kampf, sobald der Schutz des Gegners gebrochen ist ("DATA DRAIN!" am Ziel); vorher ist das Feld abgedunkelt. Direkt aus dem Menü heraus geht er nicht.
- **Virus-Infektion immer im Blick:** kleines Virus-Symbol mit Prozent an Kites Gesicht, sobald er Data Drain kann. Grün ist sicher, ab 60 % gelb, ab 80 % rot und pulsierend. Jeder Data Drain kann sie erhöhen, Gegner ohne Data Drain besiegen senkt sie. Abschalten: Optionen, Gruppenanzeige.
- **Reiter Data Drain** im Menü mit derselben Anzeige in groß.
- **Tauschfenster** für NPCs, Gruppenmitglieder und Mitspieler, mit Vergleich (siehe Tabelle). Abschalten: Optionen, "Tauschen und Handel". Geschenke laufen weiter über das Fenster des Spiels.
- **Mehr Einträge pro Seite** bei Zauber, Items, Ausrüstung und Belegen: die Liste füllt jetzt das Fenster.
- Nach L1 / R1 ist im neuen Reiter gleich der obere Teil markiert statt der Knöpfe unten.
- **Ausloggen** steht in der Stadt unten im neuen Menü: zweimal A. Vorher speichern.

## Neu in 0.11.0

- **Symbole** für alle Zauber, Items und Ausrüstungsarten: in der Schnellleiste, im Menü, im Laden, bei der Beute und im Handel. Die Farbe zeigt das Element. Abschalten: Optionen, Haken bei "Symbole" weg. Die Bilder stammen aus dem Aura-Beispiel-Mod Aether (CC0).
- In der Leiste sitzt die Taste jetzt als kleine Marke am Symbol; lange Namen werden erst kleiner geschrieben, dann abgekürzt.

## Neu in 0.10.1

- **Tor zurück** steht unten im neuen Menü, wenn ihr in einem Gebiet draußen seid: zweimal A, dann geht es zurück in die Stadt. Im Kampf geht es nicht, im Dungeon und in der Stadt fehlt der Knopf (wie im Original). Online kommt die Gruppe mit.
- Das **Beutefenster** ist nicht mehr durchsichtig.

## Neu in 0.10.0

- **Leiste wechselt wie in FF14**: Unten liegt nur noch eine Leiste. Sie zeigt die Belegung von L2, solange du **R2** hältst die von R2. Wer beide sehen will: Optionen, Haken bei "Leiste wechselt mit L2 / R2" weg.
- L2 oder R2 länger halten (um auf die Leiste zu schauen) schaltet beim Loslassen nicht mehr in die Ego-Sicht. Kurz antippen tut es weiter.
- **Empfohlenes Level** im Quest-Tracker und im Reiter Quests: das Kampflevel des Gebiets. Die Mod liest es am Chaos Gate und merkt es sich, also das Gate einmal öffnen (oder das Gebiet betreten). Quests ohne festes Gebiet haben keines. Rot heißt mehr als 4 Level über Kite.
- **Gruppe**: Mitglieder direkt einladen oder entfernen (zum Entfernen zweimal A). Das geht nur in der Stadt.
- **Heilen**: Heilzauber gehen an das lebende Gruppenmitglied mit den wenigsten LP (in Prozent), Wiederbelebung an Gefallene.
- **Laden**: Vergleich für das markierte Teil für alle in der Gruppe, dazu eine Liste der Verbesserungen.
- **Beute und Tausch**: kleinere Fenster am rechten Rand, die Auras eigene Fenster nicht verdecken.
- **Gate**: Nach der Wahl eines Gebiets ist "Warpen" sofort markiert.
- Lehnt das Spiel etwas ab, steht jetzt der Grund in der Meldung. Zum Beispiel "kein Gegner in Reichweite", "zu wenig SP" oder "niemand ist bewusstlos".
- **Spielmenü** und **Original-Gate** (Knöpfe unten) bleiben offen stehen und wählen nicht mehr gleich die erste Zeile.

## Neu in 0.9.0

- **R3** visiert im Kampf einen Gegner fest an (seit 0.14.2 wieder entfernt).
- Gut zu wissen: Solange ein Gegner fest anvisiert ist, geht die Aktionstaste nur auf ihn, nicht auf Truhen oder Leute. Die Sperre endet, wenn er besiegt oder weit weg ist, oder mit **Esc** auf der Tastatur. Ein Mod kann sie nicht lösen.
- **Neuer Look** für alle Teile: gemeinsame Farben, feine Ecken, Balken mit Glanz und weichem Verlauf, Tastensymbole in Farbe.
- **Gesichter** in der Gruppenanzeige (abschaltbar unter Optionen: "Gesichter zeigen").
- Status und Ausrüstung in zwei Spalten, Elemente im Gate farbig, richtige Umlaute überall.
- Minimap: Beim Händler und nach Gesprächen erscheint keine leere Kartenbox mehr.

## Neu in 0.8.0

- **L2 / R2 + Taste** direkt vom Controller, ohne Steam-Aktionsebenen. Kurz antippen macht weiter Ego-Perspektive bzw. Kamera zurück.
- **L1 / R1** wechselt die Reiter in Menü und Gate, **B** geht eine Ebene zurück.
- Kein Textfeld-Trick mehr, der die Steam-Tastatur öffnen konnte.
- Minimap: Namen überdecken sich nicht mehr. Stadtkarte und Gate sind jetzt am PC getestet.
- Die Schnellleiste liegt nicht mehr über der Gruppenanzeige: sie sitzt tiefer und rückt zur Seite.
- Braucht Aura vom 23.12.2026 oder neuer.

## Neu in 0.7.1 bis 0.7.6 (am PC getestet)

- Minimap: Kites Pfeil ist türkis mit dunklem Rand. In Städten ist die Karte hineingezoomt (füllt die Box, Zoom unter Optionen > Minimap), Orte und Händler sind markiert: H = Händler, E = Elfen-Laden, S = Speichern, Z = Zucht.

- Die alte Gruppenleiste unten blitzt beim Warpen und nach Szenen nicht mehr auf.

- Beim Schliessen mit B blitzt das alte Menü nicht mehr auf.

- Schnellleiste belegen geht jetzt auch ohne die Steam-Umschaltung: Reiter Zauber > Schnellleiste belegen.
- Menü und Gate haben einen deckenden Hintergrund: beim Reiterwechsel scheint nichts mehr durch.
- Minimap bleibt auch in der Stadt (sie hängt nicht mehr am Menü-Zustand des Spiels).

- Charaktermenü lässt sich sofort mit dem Controller bedienen (vorher erst nach der Maus).
- Kein Flackern mehr, wenn die Maus über dem Menü ist.
- Minimap ersetzt die Karte des Spiels jetzt wirklich (vorher blieb die Originalkarte stehen).
- Einstellungen im Reiter **Optionen** statt im Mods-Fenster.
- Quest-Tracker an/aus mit F9, nicht mehr auf Titelbild und Desktop.

## Bekannt / noch zu testen

- Das Menü hält Kites Spiel an, wie das Spielmenü (online läuft die Welt weiter).
- Minimap: braucht für das Kartenbild den Vulkan-Renderer; sonst erscheint ein Radar unter der
  Karte des Spiels.
- Fotos von allem, was komisch aussieht, helfen beim Nachjustieren.

## Herkunft

Deck UI ist ein inoffizieller Fan-Mod für [Aura](https://github.com/denoflionsx/Aura) und enthält keine Dateien des Spiels, nur
eine kleine Liste, welche Gegnerart gegen welches Element schwach ist.
Die Symbole stammen aus Aether, einem Beispiel-Mod von Aura (CC0).
