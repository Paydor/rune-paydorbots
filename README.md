# PaydorBots for Rune Gold

Developed by [Hamm Software](https://www.hamm-software.com).

**[Download PaydorBots v0.1.0](https://github.com/HammSoftware/rune-paydorbots/releases/download/v0.1.0/PaydorBots-v0.1.0.zip)** · [Server setup](docs/guide.md#dedicated-server)

Play Rune Gold multiplayer maps on your own or with friends. Bots join as opponents and teammates. When a friend joins, a bot makes room.

![Five PaydorBots posing with weapons and shields in Rune Gold](docs/images/lineup.jpg)

*Five bots pose for a group shot on `DM-Havlamahl`.*

## Install two files

1. Close **Rune Gold**. [Download the ZIP](https://github.com/HammSoftware/rune-paydorbots/releases/download/v0.1.0/PaydorBots-v0.1.0.zip) and open it.
2. Open the **System** folder inside the ZIP.
3. Copy **`PaydorBots.u`** and **`PaydorBots.int`** into your game's **System** folder, next to `Rune.exe`. If you're updating, replace both files.

That's it. Rune Gold Remastered works too. You don't need to install RuneBots separately.

## Play your first match

1. Start Rune Gold and open **Multiplayer → Server**.
2. On the **Match** tab, set **Game Type** to **PaydorBots Deathmatch**. Choose **DM-Ruins** under **Map Name**.
3. Open **Settings**, choose **Novice** under **Base Skill** and click **Start Practice Session**.

Up to **five bots** join automatically. You can leave **Minimum Players** at zero.

| 1. Pick a game type and map | 2. Pick a skill level and start |
| --- | --- |
| [![Match showing PaydorBots Deathmatch and DM-Ruins](docs/images/match.jpg)](docs/images/match.jpg) | [![Settings showing Novice and Start Practice Session](docs/images/settings.jpg)](docs/images/settings.jpg) |

## Pick a game

Choose the game type with **PaydorBots** in its name.

| Deathmatch · `DM-Hildir` | Team Deathmatch · `DM-Team_ships` |
| --- | --- |
| ![Two bots fighting in the halls of Hildir](docs/images/deathmatch.jpg) | ![Red and blue bots fighting on a Viking ship](docs/images/team-deathmatch.jpg) |
| Everyone fights everyone. Bots come back after each defeat. | Pick a side. Bots balance the teams and flank opponents. |
| **Arena · `AR-Theatre`** | **Headball · `HB-Agora`** |
| ![Two armed bots duelling in the arena](docs/images/arena.jpg) | ![Red and blue bots meeting in Agora](docs/images/headball.jpg) |
| Choose your weapons and wait for your duel. Bots gear up and join the queue too. | Hit your team's ready switch. Bots carry heads, protect the carrier and defend the goal. |

## Prefer three opponents?

In a solo Deathmatch, press **Tab**, type the following command and press **Enter**.

```text
mutate paydorbots quota 4
```

That's **you + three bots**. The game remembers this number. Use `mutate paydorbots quota 6` to restore the default. PaydorBots keeps one slot open, so a four-player match needs at least five slots.

<details>
<summary>More commands and quick fixes</summary>

| What you want | What to type |
| --- | --- |
| Check the player count | `mutate paydorbots status` |
| Add one bot | `mutate paydorbots add` |
| Remove one bot | `mutate paydorbots remove` |
| Remove all bots and stop filling | `mutate paydorbots removeall` |
| Resume automatic filling | `mutate paydorbots fill` |

**Can't find the game types?** Check that both files are right next to `Rune.exe`. If you see `System/System`, move them up one folder and restart Rune.

**No bots?** Check that you chose a PaydorBots game type. Enter `mutate paydorbots quota 6`. The **Minimum Players** field doesn't control PaydorBots.

**Playing on a server?** Only a logged-in admin can use these commands there. See the [server and configuration guide](docs/guide.md) for admin access, custom names, logging and building from source.

</details>

## Credits

[Hamm Software](https://www.hamm-software.com) developed PaydorBots using [RuneBots v2b and HOVBots](https://www.moddb.com/mods/rune-bots) by **Atif “eagleAR” Riaz**. Thanks to **Zodiak** for testing and suggestions, **Blade_Sword** for sharing the original archive and **Human Head Studios** for Rune and Halls of Valhalla.

[Original RuneBots readme](RuneBots-v2b-Readme.txt)

## License and source code

The original code and changes made for PaydorBots are available under the [Mozilla Public License 2.0](LICENSE). See the [third-party notices](THIRD-PARTY-NOTICES.md) for RuneBots, HOVBots and game content.

[Browse the source for v0.1.0](https://github.com/HammSoftware/rune-paydorbots/tree/v0.1.0) · [Download the source](https://github.com/HammSoftware/rune-paydorbots/archive/refs/tags/v0.1.0.zip)
