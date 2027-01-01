# PaydorBots server and configuration guide

PaydorBots was developed by [Hamm Software](https://www.hamm-software.com). [Back to the quick start](../README.md)

## Dedicated server

1. Copy `PaydorBots.u` and `PaydorBots.int` from the ZIP into the server's Rune Gold `System` folder.
2. In the server INI, add `ServerPackages=PaydorBots` under the existing `[Engine.GameEngine]` heading. Keep the other packages. If you're upgrading, replace the old `ServerPackages=PaydorRB` and `ServerPackages=PaydorH` entries with this one line.
3. Open a terminal in `System` and run this command for a LAN Deathmatch on Ruins.

```text
UCC.exe server DM-Ruins?game=PaydorBots.PaydorDeathMatch -lanplay
```

For another mode, choose a game class and a compatible map from the table. Players can download the package when they join or install the same release ZIP beforehand.

| Mode | Example map | Game class |
| --- | --- | --- |
| Deathmatch | `DM-Ruins` | `PaydorBots.PaydorDeathMatch` |
| Team Deathmatch | `DM-Ruins` | `PaydorBots.PaydorTeamGame` |
| Arena | `AR-Theatre` | `PaydorBots.PaydorArena` |
| Headball | `HB-Agora` | `PaydorBots.PaydorHeadBall` |

## Player count and bot names

The default quota is **six players including humans**. Bots leave as people join. PaydorBots keeps one slot open, so a quota of eight needs at least nine player slots. Use the quota to control bot numbers. The old **Minimum Players** field has no effect on automatic filling.

To change the defaults, create or edit `System/PaydorBots.ini` before starting the game or server.

```ini
[PaydorBots.PaydorBotControl]
Quota=8
AutoFill=True
BotNames[0]=Erik
BotNames[1]=Leif
FemaleBotNames[0]=Astrid
DebugNavigation=False
```

Both name lists are optional. Each accepts entries numbered 0 to 63. Bots choose unused names at random. Female models try `FemaleBotNames` first. All bots can fall back to `BotNames`, built-in names and finally numbered names.

Set `DebugNavigation=True` to log routes and Headball decisions on every map.

## Live commands

Open Rune's console during a PaydorBots match. Local practice needs no login. For network games, set `AdminPassword` under `[Engine.GameInfo]` in the server INI before launch. Join the game, enter `adminlogin YOUR_PASSWORD` with your own password, then use the commands below. Finish with `adminlogout`.

| Command | Result |
| --- | --- |
| `mutate paydorbots status` | Show human and bot counts and the saved quota. |
| `mutate paydorbots add` | Add one bot for this match if there's room. |
| `mutate paydorbots remove` | Remove one bot for this match. |
| `mutate paydorbots removeall` | Remove all bots and keep automatic filling off across map changes. |
| `mutate paydorbots fill` | Resume automatic filling with the saved quota. |
| `mutate paydorbots quota 8` | Save a target of eight players and resume automatic filling. |
| `mutate paydorbots debug on` | Log routes, blocked paths, learned crossings and Headball decisions for this map. |
| `mutate paydorbots debug off` | Stop logging those decisions for this map. |

If your server tool provides an engine console, you can also enter `set PaydorBots.PaydorBotControl PendingCommand add`. Replace `add` with any command above, omitting `mutate paydorbots`. The server runs each command once and logs the result.

## How bots play

- **Deathmatch and Team Deathmatch.** Bots give humans and other bots equal priority. Teammates spread out and try to flank an opponent another bot is chasing.
- **Arena.** Bots look for a weapon and a compatible shield, then queue for a fight.
- **Headball.** Use your team's ready switch if you're playing. Bot-only teams use their own switch or signal readiness after 55 seconds if they can't reach it. Bots collect heads, escort carriers, defend goals and take airborne shots from jump pads.
- **Team balance.** In Team Deathmatch and Headball, bots can switch sides without respawning or losing points. Humans choose their own team.
- **Combat.** Bots time swings for melee range, make room for longer weapons, feint, dodge and counterattack. They occasionally throw a weapon when the path is clear. Higher difficulty improves reactions and defense. Health and weapon damage stay the same.
- **Navigation.** Bots share routes they discover during each match, even on maps without authored paths. They use Rune navigation points and RuneBots waypoints, remember doors, lifts and jump pads, operate levers, make room in passages and judge landings and drops. Each bot waits longer before retrying a repeatedly blocked route. Custom map scripts may need extra support.

## Upgrading

Replace both PaydorBots files in `System`. All bot classes now ship in `PaydorBots.u`, so you can remove the older `PaydorRB.u` and `PaydorH.u`. A separate RuneBots v2b installation can stay in place.

## Build from source

Use Python 3 and a Rune Gold installation. Run these commands from the [source repository](https://github.com/HammSoftware/rune-paydorbots) root, replacing the example path with your game folder.

```text
python3 tools/build.py "/path/to/Rune Gold"
python3 tools/package-release.py out/PaydorBots.zip
```

On Linux, append `--launcher wine` to the first command. UCC compiles `PaydorBots/Classes` into `System/PaydorBots.u`. The second command creates the release ZIP.

For a release, rebuild and commit the compiled package, push a version tag such as `v0.1.0`, then run **Release ZIP** manually in GitHub Actions with that tag.
