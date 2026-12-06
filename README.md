# PaydorBots for Rune Gold

PaydorBots extends RuneBots v2b with bot respawns, team and objective play, and navigation on maps without authored waypoints. It works with Rune Gold, including the Gold Remastered setup used for testing.

- **Deathmatch and Team Deathmatch.** Bots stay in the match and respawn after death.
- **Arena.** Bots join the queue, enter duels and play for round wins.
- **Headball.** Bots hunt for loose heads after 1.5 seconds without a combat action, then go for the nearest goal that can score for their team. They look for heads and opponents even when those are out of sight, and aim blade attacks at the head in close combat. Limbs come after heads when limb scoring is enabled.
- **Map navigation.** Bots use existing PathNodes and look for safe routes on maps without authored waypoints. They can jump short gaps, climb low ledges, step down to safe ground and use Rune's standard upward bounce zones. If they stop making progress, they look for another route, including doors, lifts and reachable levers. Custom scripted mechanisms can still require map-specific support.

## Install

1. Download `PaydorBots-vX.Y.Z.zip` from [Releases](https://github.com/Paydor/rune-paydorbots/releases).
2. Extract it into your Rune Gold directory, the folder that contains `System`. Allow replacement of older **PaydorBots** files when upgrading. The ZIP includes all required bot packages and leaves your original RuneBots v2b files in place.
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
```

The optional `BotNames` entries rename new bots in order. Add up to 32 entries, starting at index zero. PaydorBots skips names that are already in use and uses the built-in names when the list is exhausted.

For live changes, set `AdminPassword` under `[Engine.GameInfo]` in the server INI. Join the server, enter `adminlogin YOUR_PASSWORD` in the game console, and use the same `mutate paydorbots` commands listed above. Enter `adminlogout` when you finish. In Headball, a team with human players still signals readiness using its usual switch.

You can also use Rune's engine console if your server administration tool exposes it. For example, `set PaydorBots.PaydorBotControl PendingCommand add` adds one bot. The same field accepts `remove`, `removeall`, `fill`, `status`, or `quota 8`. The server consumes each command once and writes the result to its log.

## Build from source

With Python 3 and a Rune Gold installation, run the following commands. The repository includes the required private bot packages.

```text
python3 tools/build.py /path/to/Rune
python3 tools/package-release.py out/PaydorBots.zip
```

On Linux add `--launcher wine` to the build command. The first command runs Rune's UCC compiler in a temporary directory and writes the new `System/PaydorBots.u` to this repository. Before tagging a release, rebuild and commit that file. A `v*` tag publishes the installable ZIP.

To reproduce the two private base packages from the original RuneBots v2b archive, run `python3 tools/vendor-runebots.py /path/to/rb_v2bfull.zip`.

## Credits

- **Paydor**, developer of PaydorBots. [www.hamm-software.com](https://www.hamm-software.com/)
- **Atif “eagleAR” Riaz**, author of RuneBots v2b and its HOVBots module, whose game classes and bot AI form the basis of PaydorBots. [RuneBots](https://www.moddb.com/mods/rune-bots)
- **Zodiak**, testing and suggestions for RuneBots v2b, as credited in the original readme.
- **Human Head Studios**, for Rune and Halls of Valhalla.
- **Blade_Sword**, for making the original RuneBots v2b archive available on ModDB.
