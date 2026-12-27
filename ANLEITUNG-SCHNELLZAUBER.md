# Schnellzauber (in Deck UI): Zauber und Items auf L2 / R2 + Taste

Im Menü belegen, im Kampf mit **L2 + Taste** oder **R2 + Taste** sofort wirken: ohne Menü,
ohne Pause. 16 Plätze: 8 auf L2, 8 auf R2 (Steuerkreuz und A/B/X/Y). Belegen lassen sich Zauber
**und** Items (Heiltränke, SP-Tränke, ...).

Ab **Deck UI 0.8.0** liest der Mod L2 und R2 direkt vom Controller. Die Aktionsebenen in Steam
braucht ihr nicht mehr. Voraussetzung: Aura vom 23.12.2026 oder neuer (aktualisiert sich selbst).

## 1. Einmalig umstellen (pro Deck)

Nur nötig, wenn ihr vorher die alte Einrichtung mit Aktionsebenen hattet.

**a) Steam:** **Steam-Taste** > **Controller-Einstellungen** > beim Layout die Vorlage
**Gamepad** wählen (oder in eurem Layout die Ebenen L2 / R2 löschen und beide Trigger wieder auf
*Linker Trigger* / *Rechter Trigger* des Gamepads stellen).

**b) Aura:** L2 und R2 wieder auf die Trigger legen. Entweder

- **im Spiel:** Overlay (L3 + R3) > **Spiel** > **Controller**: in der Zeile **L2** auf
  **+** gehen, A drücken und L2 ziehen; bei **R2** genauso, oder
- **in der Datei** (Desktop-Modus, Spiel beendet): im Aura-Ordner `imoq_input.ini` die zwei Zeilen
  ```
  l2=key:PageUp,pad:axis:lefttrigger+
  r2=key:PageDown,pad:axis:righttrigger+
  ```

Das ist die Standardbelegung von Aura. Fehlt sie, zeigt der Mod links die Meldung
„L2 / R2 fehlen in Auras Steuerung“.

## 2. Belegen

1. Menütaste, Reiter **Zauber** oder **Items** (mit **L1 / R1** wechseln).
2. Mit dem Steuerkreuz einen Zauber oder ein Item **markieren** (nicht bestätigen).
3. **L2 + Taste** oder **R2 + Taste** drücken. Es erscheint "... liegt jetzt auf L2 + B".
   Belegte Zeilen zeigen ihre Taste.

Oder ohne Tastenkombination: Reiter **Zauber** > ganz oben **Schnellleiste belegen** > Taste
wählen > Zauber oder Item wählen. Die Belegung gehört zum Charakter; bisherige bleibt erhalten.

## 3. Im Kampf

- **L2/R2 + Taste**: Zauber oder Item geht sofort los. Die Leiste zeigt die Belegung.
- **Angriffs-/Schwächungszauber** treffen Kites Ziel, sonst den nächsten Gegner.
- **Heilzauber und Heiltränke** gehen automatisch an Bewusstlose zuerst, sonst an wen am wenigsten
  HP hat (abschaltbar in den Einstellungen).
- Klappt etwas nicht, steht links kurz in Rot warum (zu wenig SP, keins mehr dabei, ...).

## Kamera

- L2 oder R2 **allein kurz antippen** macht weiter das Gewohnte: L2 Ego-Perspektive, R2 Kamera zurück.
- Mit einer zweiten Taste zusammen wird nur gezaubert, die Kamera bleibt stehen.
- Stört das Antippen: **Optionen** > **L2 / R2 kurz antippen** abschalten.
