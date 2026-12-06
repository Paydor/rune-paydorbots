# PaydorBots for Rune Gold

PaydorBots extends RuneBots v2b with bot respawns, team and objective play, and navigation on maps without authored waypoints. It works with Rune Gold, including the Gold Remastered setup used for testing.

- **Deathmatch and Team Deathmatch.** Bots stay in the match and respawn after death.
- **Arena.** Bots join the queue, enter duels and play for round wins.
- **Headball.** Bots hunt for loose heads after 1.5 seconds without a combat action, then go for the nearest goal that can score for their team. They look for heads and opponents even when those are out of sight, and aim blade attacks at the head in close combat. Limbs come after heads when limb scoring is enabled.
- **Map navigation.** Bots use existing PathNodes on maps that have them and look for reachable ground on maps that lack them. They favor less recently visited routes and can ride supported lifts, use doors and pull reachable door levers. Complex scripted mechanisms can still need map-specific waypoints.

## Install

1. Download `PaydorBots-vX.Y.Z.zip` from [Releases](https://github.com/Paydor/rune-paydorbots/releases).
2. Extract it into your Rune Gold directory, the folder that contains `System`. This adds `System/PaydorBots.u` and `System/PaydorBots.int` alongside your game files.
3. On a fresh installation, run `Install-RuneBots-Dependency.ps1` from PowerShell in your Rune directory. It checks for RuneBots v2b and uses `rb_v2bfull.zip` from your Rune folder or Downloads. If it needs the ZIP, it opens the official download page. You can also download [the original RuneBots v2b ZIP](https://www.moddb.com/mods/rune-bots/downloads/rune-bots-version-20) yourself and copy the following four files from its `System` folder into your game's `System` folder. An existing v2b installation already has them.

   - `RuneBots.u` and `RuneBots.int`
   - `HOVBots.u` and `HOVBots.int`

4. Start Rune Gold. In the multiplayer host menu, select one of the four **PaydorBots** game types and choose a map.

A PaydorBots game uses PaydorBots to manage the bots. Original **RB** game types can still be selected separately. You can use the same maps and play the same PaydorBots modes whether you added the dependency today or already had RuneBots v2b installed. The release contains only our add-on and installation files. Copying the four dependency files gives you the bot code and leaves the original map pack out.

## Control the bots

Open Rune's console during a PaydorBots match.

| Console command | Action |
| --- | --- |
| `mutate paydorbots status` | Show the bot count and fill quota |
| `mutate paydorbots add` | Add one bot |
| `mutate paydorbots remove` | Remove one bot |
| `mutate paydorbots removeall` | Remove all bots and pause automatic filling |
| `mutate paydorbots quota 8` | Fill up to eight total participants, including humans |
| `mutate paydorbots fill` | Resume filling to the saved quota |

If people join, bots make room so the total stays near the fill quota. One server slot stays open for a join. Setting a quota also turns automatic filling back on. Adding or removing one bot adjusts the current match. The saved automatic fill setting applies again on the next map.

## Dedicated server

From the game's `System` directory, start UCC with a PaydorBots game class:

```text
UCC.exe server DM-Ruins?game=PaydorBots.PaydorDeathMatch -lanplay
```

| Mode | Game class |
| --- | --- |
| Deathmatch | `PaydorBots.PaydorDeathMatch` |
| Team Deathmatch | `PaydorBots.PaydorTeamGame` |
| Arena | `PaydorBots.PaydorArena` |
| Headball | `PaydorBots.PaydorHeadBall` |

Use a compatible map for the game type. Arena maps typically start with `AR-`, and Headball maps with `HB-`.

For network games, add these lines to the existing `[Engine.GameEngine]` section of the server INI so Rune can send bot packages to joining players. Players can also install the same RuneBots v2b packages locally.

```ini
ServerPackages=RuneBots
ServerPackages=HOVBots
```

To set a startup quota, create `System/PaydorBots.ini` with these settings:

```ini
[PaydorBots.PaydorBotControl]
Quota=8
AutoFill=True
```

For live changes, set `AdminPassword` under `[Engine.GameInfo]` in the server INI. Join the server, enter `adminlogin YOUR_PASSWORD` in the game console, and use the same `mutate paydorbots` commands listed above. Enter `adminlogout` when you finish. In Headball, a team with human players still signals readiness using its usual switch.

You can also use Rune's engine console if your server administration tool exposes it. For example, `set PaydorBots.PaydorBotControl PendingCommand add` adds one bot. The same field accepts `remove`, `removeall`, `fill`, `status`, or `quota 8`. The server consumes each command once and writes the result to its log.

## Build from source

With Python 3 and a Rune Gold installation containing the four original RuneBots v2b packages, run:

```text
python3 tools/build.py /path/to/Rune
python3 tools/package-release.py out/PaydorBots.zip
```

On Linux add `--launcher wine` to the build command. The first command runs Rune's UCC compiler in a temporary directory and writes the new `System/PaydorBots.u` to this repository. Before tagging a release, rebuild and commit that file. A `v*` tag publishes the installable ZIP.

## Credits

- **Paydor**, developer of PaydorBots. [www.hamm-software.com](https://www.hamm-software.com/)
- **Atif “eagleAR” Riaz**, author of RuneBots v2b and its HOVBots module, whose game classes and bot AI form the basis of PaydorBots. [RuneBots](https://www.moddb.com/mods/rune-bots)
- **Zodiak**, testing and suggestions for RuneBots v2b, as credited in the original readme.
- **Human Head Studios**, for Rune and Halls of Valhalla.
- **Blade_Sword**, for making the original RuneBots v2b archive available on ModDB.
