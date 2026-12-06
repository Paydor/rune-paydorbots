# PaydorBots for Rune Gold

PaydorBots extends RuneBots v2b with bot respawns, team and objective play, and navigation on maps without authored waypoints. It works with Rune Gold, including the Gold Remastered setup used for testing.

The original Rune maps shipped without dedicated bot routes. PaydorBots find their own way and build a shared navigation graph from scratch each match. They also use the map's navigation actors and any RuneBots waypoints that are available.

Improvements and forks are welcome. [PaydorBots source repository](https://github.com/Paydor/rune-paydorbots)

- **Deathmatch and Team Deathmatch.** Bots and human opponents have the same targeting priority. In Team Deathmatch the bots spread out across opponents, look for a usable flank when a teammate is already pursuing the same opponent, and switch sides when needed to even the teams. Existing bots make the switch without a respawn, and the balance stays within the configured fill target.
- **Arena.** Bots can play Arena matches. They look for a weapon and a compatible shield, then enter the queue and wait for their turn to fight.
- **Headball.** Bots play and score in Headball. They activate the ready switch for an all-bot team, collect heads, escort carriers and guard goals. They can use jump pads to take an airborne shot when the basket is clear. Automatic balance moves existing bots between the teams available on that map without a respawn or score penalty. Human players choose their own team.
- **Combat.** Bots swing within melee reach or just before a closing opponent enters reach. They can feint, make room for a long weapon, sidestep or counter when their opponent finishes a swing. Higher difficulty improves reactions and defensive decisions. Weapon damage and bot health stay at their normal values. Bots occasionally throw a weapon across a clear lane.
- **Map navigation.** Bots use Rune's authored waypoints and build a shared graph of walkable ground as they explore. They remember successful crossings at doors, lifts and jump pads for the current map. Each bot also remembers approaches that blocked its progress and gives repeated failures a longer cooldown. They make room in passages, use levers, steer toward a landing spot and estimate whether a drop is survivable. Custom scripted mechanisms can require map-specific support.

## Install

1. Download the [current repository ZIP](https://github.com/Paydor/rune-paydorbots/archive/refs/heads/main.zip), or use a packaged ZIP from [Releases](https://github.com/Paydor/rune-paydorbots/releases) when one is available.
2. Open the ZIP and copy `System/PaydorBots.u` and `System/PaydorBots.int` into your Rune Gold `System` directory. Replace the previous copies when upgrading.
3. Start Rune Gold. In the multiplayer host menu, select one of the four **PaydorBots** game types and choose a map.

All bot classes are in `PaydorBots.u`. When upgrading from an earlier PaydorBots build, you can remove its former `PaydorRB.u` and `PaydorH.u` files. PaydorBots runs alongside a separate RuneBots v2b installation and supports maps with authored RuneBots paths.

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
| `mutate paydorbots debug on` | Log routes, blocked approaches, learned crossings and Headball decisions for the current map |
| `mutate paydorbots debug off` | Turn that logging off |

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

For network games, add this line to the existing `[Engine.GameEngine]` section of the server INI. Replace the old `ServerPackages=PaydorRB` and `ServerPackages=PaydorH` entries when upgrading. Joining players can download the package through Rune or install the same PaydorBots ZIP locally.

```ini
ServerPackages=PaydorBots
```

To set a startup quota, create `System/PaydorBots.ini` with these settings:

```ini
[PaydorBots.PaydorBotControl]
Quota=8
AutoFill=True
BotNames[0]=Example
BotNames[1]=Another Bot
FemaleBotNames[0]=Astrid
```

Each roster accepts up to 64 entries, starting at index zero. PaydorBots chooses an unused name at random. A bot with a female character model first draws from `FemaleBotNames`. When the matching roster runs out of names, PaydorBots uses the general roster, built-in names and a numbered name if needed.

Set `DebugNavigation=True` in the same section to enable the logs automatically on each map. Logging is off by default.

For live changes, set `AdminPassword` under `[Engine.GameInfo]` in the server INI. Join the server, enter `adminlogin YOUR_PASSWORD` in the game console, and use the same `mutate paydorbots` commands listed above. Enter `adminlogout` when you finish. In Headball, a team with human players still signals readiness using its usual switch. An all-bot team that cannot reach its switch signals readiness after 55 seconds.

You can also use Rune's engine console if your server administration tool exposes it. For example, `set PaydorBots.PaydorBotControl PendingCommand add` adds one bot. The same field accepts `remove`, `removeall`, `fill`, `status`, `quota 8`, `debug on` and `debug off`. The server consumes each command once and writes the result to its log.

## Build from source

With Python 3 and a Rune Gold installation, run the following commands to rebuild the bot package and assemble a ZIP.

```text
python3 tools/build.py /path/to/Rune
python3 tools/package-release.py out/PaydorBots.zip
```

On Linux add `--launcher wine` to the build command. UCC compiles the UnrealScript sources in `PaydorBots/Classes` into `System/PaydorBots.u`. Before publishing a release, rebuild and commit that package. Create the version tag and manually run the **Release ZIP** workflow for it.

PaydorBots adapts the UnrealScript in RuneBots v2b and its HOVBots module. The original readme and attribution are included.

## Credits

- **Paydor**, developer of PaydorBots. [www.hamm-software.com](https://www.hamm-software.com/)
- **Atif “eagleAR” Riaz**, author of RuneBots v2b and its HOVBots module, whose game classes and bot AI form the basis of PaydorBots. [RuneBots](https://www.moddb.com/mods/rune-bots)
- **Zodiak**, testing and suggestions for RuneBots v2b, as credited in the original readme.
- **Human Head Studios**, for Rune and Halls of Valhalla.
- **Blade_Sword**, for making the original RuneBots v2b archive available on ModDB.
