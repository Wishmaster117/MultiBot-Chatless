<p align="center">
  <img width="440" height="440" alt="MultiBot Chatless" src="https://github.com/user-attachments/assets/08aa1768-f5c2-49ce-9fe0-a22adb184ce7" />
</p>

# MultiBot Chatless

Manage your Playerbots in **World of Warcraft 3.3.5a** from a single interface.
Build a party, give orders, inspect gear and plan a raid without typing a command for every bot.

MultiBot uses the [server Bridge][bridge] to exchange data with AzerothCore and Playerbots.
This keeps most automatic requests and replies out of chat. Manual commands and some bot feedback remain available.

[Install](#installation) · [First party](#your-first-party) · [Features](#features) ·
[Help](#troubleshooting) · [Contributors](#contributors)

## Installation

**Players** need a server running [mod-playerbots][bots] with [mod-multibot-bridge][bridge]
for the structured controls. **Server admins** can follow the [Bridge installation guide][setup].

1. Close the game and [download the addon][zip].
2. Extract the archive and rename the folder containing `MultiBot.toc` to `MultiBot`.
3. Put that folder in `World of Warcraft/Interface/AddOns/`. Check the final path below.
4. Start the game, select **AddOns** on the character screen and enable **MultiBot**.

```text
World of Warcraft/Interface/AddOns/MultiBot/MultiBot.toc
```

If you use Git, run this from your game's `Interface/AddOns` directory for a fresh installation.

```bash
git clone https://github.com/Wishmaster117/MultiBot-Chatless.git MultiBot
```

## Your first party

1. Open MultiBot with the minimap button or type `/mb`. The aliases `/mbot` and `/multibot` also work.
2. Open **My Bots** and connect a character you control. Wait for its status to update.
3. Once grouped, try **Follow** and **Stay**. Select a target in the game before issuing **Attack**.
4. Open **Key Bindings → MultiBot** to assign shortcuts. No keys are assigned by default.

Use the **Faction Banner** to connect or disconnect eligible bots in your current group together.
Disconnecting bots this way keeps their group slots. Use [Raidus](docs/RAIDUS_GUIDE.md)
to change the roster or plan a different layout.

**Automatically reconnect group bots** is enabled per character by default. Turn it off in MultiBot
options (`/mbopt`) to reconnect manually. With a compatible Bridge, automatic login is limited to eligible
characters on your account, linked accounts and AddClass bots still in your party or raid.
Guild membership alone never qualifies. On older servers the addon skips automatic reconnect.

## Features

| What you want to do | Where to start |
| --- | --- |
| Find and manage bots | My Bots, Group, Guild, Friends and Favorites show presence and connection controls. |
| Build a group | Use Creator to add a bot by class or initialize a target or group. |
| Plan a raid | Arrange eight groups of five in Raidus. Balance, save and review the layout before applying it. |
| Direct combat | Change strategies, choose a formation, issue orders by role or use RTSC positioning. |
| Recover after a fight | Ask bots to drink, release, revive at a spirit healer or summon. |
| Manage equipment | Inspect bags, switch outfits, move items, trade, sell or deposit items. Review Autogear before applying. |
| Distribute loot | Set item rules, roll as a group and review master loot candidates. |
| Progress through quests | Accept quests, interact with NPCs and objects, choose rewards or abandon quests. |
| Manage characters | Inspect reputation and skills, learn spells, customize talents and glyphs or manage SelfBot. |
| Use class tools | Control hunter pets, manage ignored spells and switch warlock stones. |
| Work on professions | Browse recipes, craft items, enchant through trade and enable gathering alerts. |

**Hunter pets** — Dismiss keeps your pet available for Call. Abandon permanently removes the pet.

### Gathering alerts

1. Ask your administrator to [enable gathering alerts][gathering] on the server.
2. Open **Units → Gathering alerts** and turn on the **bell** for this character.
3. Choose mining, herbalism or both. Enable **Gather** on the party bots you control that should report nodes.
4. Choose whether to show coordinates, play a sound or place waypoints.

**TomTom is optional.** Without it, you still get local messages, coordinates and sound if enabled.
Changing alert preferences leaves bot strategies untouched. A bot with Gather off can still collect nearby
resources through its Loot strategy.

## Troubleshooting

| Symptom | First check |
| --- | --- |
| MultiBot is missing from AddOns | Check that `MultiBot.toc` sits directly inside `AddOns/MultiBot`. |
| The UI opens but controls are unavailable | Check that the server loaded the [Bridge][bridge], then reconnect. |
| No resource alerts | Check the bell, profession filter, bot strategy and skill. Scans pause in combat. |
| Some chat remains | Manual commands such as `who`, `co ?`, `nc ?` and `ss ?` still use chat. |

For a reproducible problem, include your addon version, the steps you took, the number of bots and any
Lua error in an [issue][issues]. Remove personal information from screenshots and logs.

**Trade compatibility** — Playerbots can send an inventory dump when a trade opens.
The addon filters this specific whisper. Before changing the trade-partner detection fallback,
trace the timing in game and verify that the dump stays hidden while ordinary whispers remain visible.

## Guides and compatibility

- [Raidus user guide](docs/RAIDUS_GUIDE.md) covers layouts and applying changes to a live raid.
- [Debug Runbook](docs/DEBUG_RUNBOOK.md) — in-game diagnostics and performance counters.
- [Project Roadmap](docs/ROADMAP.md) — merged changes, pending tests and priorities.
- [Bridge documentation][bridge] covers server configuration, capabilities and permissions.

The addon ships with `enUS`, `enGB`, `frFR`, `esES`, `deDE`, `ruRU`, `zhCN` and `koKR`.

## Contributors

Maintained by [Wishmaster117](https://github.com/Wishmaster117) (TheWarlock).
Thanks to the community members who submitted these changes.

| Contributor | Contribution |
| --- | --- |
| [<img src="https://github.com/Vezajin.png?size=64" width="32" alt=""> Vezajin](https://github.com/Vezajin) | Itemus search ([#102][pr102]), key bindings ([#103][pr103]), bar sizing ([#104][pr104]), raid loot candidates ([#105][pr105]) and trade replies ([#106][pr106]). |
| [<img src="https://github.com/Daxaar.png?size=64" width="32" alt=""> Daxaar](https://github.com/Daxaar) | Party gathering alerts and optional TomTom waypoints ([#99][pr99]). |
| [<img src="https://github.com/opicron.png?size=64" width="32" alt=""> opicron](https://github.com/opicron) | Inventory handling for items missing from the client cache ([#93][pr93]). |
| [<img src="https://github.com/EvilTactician.png?size=64" width="32" alt=""> EvilTactician](https://github.com/EvilTactician) | Submitted the fix for party member counts on 3.3.5a ([#91][pr91]). |

Special thanks to **Macx-Lio** for the original MultiBot Module and **Jellypowered** for earlier
Bridge work. The [audit history](docs/AUDIT_HISTORY.md) preserves the historical credits and commit references.

[GPL-3.0 license](LICENSE)

[bridge]: https://github.com/Wishmaster117/mod-multibot-bridge
[setup]: https://github.com/Wishmaster117/mod-multibot-bridge#installation
[gathering]: https://github.com/Wishmaster117/mod-multibot-bridge/blob/main/docs/INTEGRATIONS.md#multibot-chatless-gathering-alerts
[bots]: https://github.com/mod-playerbots/mod-playerbots
[zip]: https://github.com/Wishmaster117/MultiBot-Chatless/archive/refs/heads/main.zip
[issues]: https://github.com/Wishmaster117/MultiBot-Chatless/issues
[pr91]: https://github.com/Wishmaster117/MultiBot-Chatless/pull/91
[pr93]: https://github.com/Wishmaster117/MultiBot-Chatless/pull/93
[pr99]: https://github.com/Wishmaster117/MultiBot-Chatless/pull/99
[pr102]: https://github.com/Wishmaster117/MultiBot-Chatless/pull/102
[pr103]: https://github.com/Wishmaster117/MultiBot-Chatless/pull/103
[pr104]: https://github.com/Wishmaster117/MultiBot-Chatless/pull/104
[pr105]: https://github.com/Wishmaster117/MultiBot-Chatless/pull/105
[pr106]: https://github.com/Wishmaster117/MultiBot-Chatless/pull/106
