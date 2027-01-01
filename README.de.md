# PaydorBots für Rune Gold

**[PaydorBots v0.1.0 herunterladen](https://github.com/Paydor/rune-paydorbots/releases/download/v0.1.0/PaydorBots-v0.1.0.zip)** · [English guide](README.md) · [Server einrichten (Englisch)](docs/guide.md#dedicated-server)

Spiele die Mehrspielerkarten von Rune Gold allein oder mit Freunden. Bots kämpfen gegen dich oder an deiner Seite. Wenn jemand dazukommt, macht ein Bot Platz.

![Fünf PaydorBots posieren mit Waffen und Schilden in Rune Gold](docs/images/lineup.jpg)

*Fünf Bots posieren auf `DM-Havlamahl` für das Gruppenbild.*

## Zwei Dateien installieren

1. Schließe **Rune Gold**. [Lade die ZIP-Datei herunter](https://github.com/Paydor/rune-paydorbots/releases/download/v0.1.0/PaydorBots-v0.1.0.zip) und öffne sie.
2. Öffne in der ZIP-Datei den Ordner **System**.
3. Kopiere **`PaydorBots.u`** und **`PaydorBots.int`** in den Ordner **System** deines Spiels. Beide Dateien gehören direkt neben `Rune.exe`. Bei einem Update ersetzt du die beiden alten Dateien.

Das war's. Du kannst auch Rune Gold Remastered verwenden. Eine separate Installation von RuneBots brauchst du nicht.

## Deine erste Runde

1. Starte Rune Gold und klicke auf **Multiplayer → Server**.
2. Wähle im Reiter **Match** bei **Game Type** den Eintrag **PaydorBots Deathmatch**. Stelle bei **Map Name** die Karte **DM-Ruins** ein.
3. Öffne **Settings**. Wähle bei **Base Skill** für den Anfang **Novice** und klicke auf **Start Practice Session**.

Bis zu **fünf Bots** steigen automatisch ein. **Minimum Players** kannst du auf null lassen.

| 1. Spielmodus und Karte wählen | 2. Schwierigkeit wählen und starten |
| --- | --- |
| [![Match mit PaydorBots Deathmatch und DM-Ruins](docs/images/match.jpg)](docs/images/match.jpg) | [![Settings mit Novice und Start Practice Session](docs/images/settings.jpg)](docs/images/settings.jpg) |

## Vier Spielmodi

Wähle immer den Eintrag mit **PaydorBots** im Namen. Die Bilder zeigen echte Bot-Partien.

| Deathmatch · `DM-Hildir` | Team Deathmatch · `DM-Team_ships` |
| --- | --- |
| ![Zwei Bots kämpfen in der Halle von Hildir](docs/images/deathmatch.jpg) | ![Rote und blaue Bots kämpfen auf dem Deck eines Wikingerschiffs](docs/images/team-deathmatch.jpg) |
| Jeder gegen jeden. Gefallene Bots steigen wieder ein. | Wähle dein Team. Die Bots gleichen die Teamgrößen aus und greifen Gegner auch von der Seite an. |
| **Arena · `AR-Theatre`** | **Headball · `HB-Agora`** |
| ![Zwei Bots im Zweikampf in der Arena](docs/images/arena.jpg) | ![Rote und blaue Bots treffen in Agora aufeinander](docs/images/headball.jpg) |
| Wähle deine Waffen und warte auf dein Duell. Auch die Bots rüsten sich aus und stellen sich an. | Betätige den Startschalter deines Teams. Die Bots sammeln Köpfe, begleiten den Träger und verteidigen das Tor. |

## Lieber gegen drei Bots spielen?

Drücke im Deathmatch **Tab**, gib den folgenden Befehl ein und drücke **Enter**.

```text
mutate paydorbots quota 4
```

Die **4** zählt alle Spieler. Wenn du allein startest, sind das **du und drei Bots**. Das Spiel merkt sich die Zahl. Mit `mutate paydorbots quota 6` stellst du den Standard wieder her. Ein Platz bleibt immer frei. Für vier Spieler brauchst du also mindestens fünf Plätze.

<details>
<summary>Weitere Befehle und Hilfe bei Problemen</summary>

| Was du tun möchtest | Befehl |
| --- | --- |
| Spieler und Bots zählen | `mutate paydorbots status` |
| Einen Bot hinzufügen | `mutate paydorbots add` |
| Einen Bot entfernen | `mutate paydorbots remove` |
| Alle Bots entfernen und das Auffüllen stoppen | `mutate paydorbots removeall` |
| Wieder automatisch auffüllen | `mutate paydorbots fill` |

**Die Spielmodi fehlen?** Prüfe, ob beide Dateien direkt neben `Rune.exe` liegen. Falls du einen Ordner `System/System` siehst, verschiebe die beiden Dateien eine Ebene nach oben. Starte Rune neu.

**Es kommen keine Bots?** Prüfe, ob der Spielmodus mit **PaydorBots** beginnt. Gib dann `mutate paydorbots quota 6` ein. Das Feld **Minimum Players** steuert die Anzahl der PaydorBots nicht.

**Du spielst auf einem Server?** Dort funktionieren die Befehle nur, wenn du als Admin angemeldet bist. Die [englische Anleitung](docs/guide.md) erklärt die Anmeldung, eigene Botnamen, Protokolle und den Bau aus dem Quellcode.

</details>

## Mitwirkende

[Paydor](https://www.hamm-software.com/) hat PaydorBots auf Grundlage von [RuneBots v2b und HOVBots](https://www.moddb.com/mods/rune-bots) von **Atif „eagleAR“ Riaz** entwickelt. Danke an **Zodiak** für Tests und Vorschläge, **Blade_Sword** für das ursprüngliche Archiv und **Human Head Studios** für Rune und Halls of Valhalla.

[Originalanleitung von RuneBots](RuneBots-v2b-Readme.txt) · [Quellcode](https://github.com/Paydor/rune-paydorbots)
