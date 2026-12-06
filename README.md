# PaydorBots for Rune Gold

PaydorBots extends RuneBots v2b with bot respawns, team and objective play, and navigation on maps without authored waypoints. It works with Rune Gold, including the Gold Remastered setup used for testing.

- **Deathmatch and Team Deathmatch.** Bots stay in the match and respawn after death.
- **Arena.** Bots look for a weapon before picking up a compatible shield. They can look for routes to equipment out of sight, then enter the queue and wait for the fight. When a map offers no usable equipment or queue route, the bots can still take part.
- **Headball.** Bots chase nearby visible heads. If they cannot see a loose head within reach, they look for an opponent and aim blade attacks at the head. They pick up heads even during combat and look for a clear shooting position about 5–15 metres from the nearest goal that can score for their team.
- **Map navigation.** Bots use existing PathNodes and look for safe routes on maps without authored waypoints. They make room when they meet in a passage, stepping aside or backing up so they can continue. They can jump short gaps, climb low ledges, step down to safe ground and use Rune's standard upward bounce zones. When they spend about eleven seconds in one small area, they look for a reachable waypoint about ten metres away, or five if the longer route is blocked. Custom scripted mechanisms can still require map-specific support.

## Install

1. Download the [current repository ZIP](https://github.com/Paydor/rune-paydorbots/archive/refs/heads/main.zip), or use a packaged ZIP from [Releases](https://github.com/Paydor/rune-paydorbots/releases) when one is available.
2. Open the ZIP and copy the four files from its `System` directory into your Rune Gold `System` directory. Allow replacement of older **PaydorBots** files when upgrading. All required bot packages are included. Your original RuneBots v2b files stay in place.
3. Start Rune Gold. In the multiplayer host menu, select one of the four **PaydorBots** game types and choose a map.

A PaydorBots match runs its own bot controller even when RuneBots v2b is installed. The ZIP includes the private packages `PaydorRB.u` and `PaydorH.u` and the original credits. You can use your existing Rune maps, including maps with authored RuneBots paths.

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

For network games, add these lines to the existing `[Engine.GameEngine]` section of the server INI. Joining players receive the packages via Rune's normal downloads, or can install the same PaydorBots ZIP locally.

```ini
ServerPackages=PaydorRB
ServerPackages=PaydorH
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

For live changes, set `AdminPassword` under `[Engine.GameInfo]` in the server INI. Join the server, enter `adminlogin YOUR_PASSWORD` in the game console, and use the same `mutate paydorbots` commands listed above. Enter `adminlogout` when you finish. In Headball, a team with human players still signals readiness using its usual switch.

You can also use Rune's engine console if your server administration tool exposes it. For example, `set PaydorBots.PaydorBotControl PendingCommand add` adds one bot. The same field accepts `remove`, `removeall`, `fill`, `status`, or `quota 8`. The server consumes each command once and writes the result to its log.

## Build from source

With Python 3 and a Rune Gold installation, run the following commands to rebuild the three bot packages and assemble a ZIP.

```text
python3 tools/build.py /path/to/Rune
python3 tools/package-release.py out/PaydorBots.zip
```

On Linux add `--launcher wine` to the build command. UCC compiles the UnrealScript sources in `PaydorRB`, `PaydorH` and `PaydorBots` and writes the compiled packages to `System`. Before publishing a release, rebuild and commit all three packages. Create the version tag and manually run the **Release ZIP** workflow for it.

The source in `PaydorRB` and `PaydorH` is adapted from the UnrealScript in RuneBots v2b. The original readme and attribution are included.

## Credits

- **Paydor**, developer of PaydorBots. [www.hamm-software.com](https://www.hamm-software.com/)
- **Atif “eagleAR” Riaz**, author of RuneBots v2b and its HOVBots module, whose game classes and bot AI form the basis of PaydorBots. [RuneBots](https://www.moddb.com/mods/rune-bots)
- **Zodiak**, testing and suggestions for RuneBots v2b, as credited in the original readme.
- **Human Head Studios**, for Rune and Halls of Valhalla.
- **Blade_Sword**, for making the original RuneBots v2b archive available on ModDB.
