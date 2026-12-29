# MultiBot Chatless and Bridge — Project roadmap

**Updated December 28, 2026** · [Debug runbook](DEBUG_RUNBOOK.md) · [Audit history][archives]

MultiBot 4.0 and the Bridge both use `main`. Questie-335 progress tracking and party gathering
alerts have shipped. The next priority is to validate automatic group reconnection, then
finish the Playerbots compatibility tests.

A merged change is present in the repository. Build results and in-game validation are tracked
separately. Leave test items open until results have been recorded for the revisions under test.

## Reference revisions

| Component | Revision | Scope |
| --- | --- | --- |
| [MultiBot Chatless][addon] | `95757f5` | Latest merge covered here, including the player guide and credits. |
| [Bridge][bridge] | `94b81dc` | Documentation following the quest progress integration. |
| Playerbots | `43b4ac6` → `dae520d` | December 26 comparison of `master` and `test-staging`. |
| AzerothCore | `020e207` | `Playerbot` branch used in the December 26 review. |

The last two rows identify the review inputs. Check local and deployed revisions independently.

## Priorities

### 1. Validate automatic group reconnection

[Issue #114](https://github.com/Wishmaster117/MultiBot-Chatless/issues/114) reports offline human
characters being logged in as bots when a player returns to a group. The report covers addon
`2ba6c39` and Bridge `d0bdf1d`. Automatic reconnect used the same login request as a manual click,
which allowed guild membership alone to qualify. The new requests require explicit Bridge support.

- [ ] Reproduce on a test server with dedicated accounts. Group an authorized bot with an offline
  human character and reconnect the leader.
- [ ] Distinguish automatic addon requests, manual Faction Banner actions and server-triggered logins.
  Repeat with the addon disabled.
- [ ] With guild bots enabled, confirm that a guild-only member stays offline and can still be
  connected manually. Check authorized account, linked and AddClass bots in parties and raids.
- [ ] Disable automatic reconnect, reload and relog. Verify that an older Bridge also prevents
  automatic requests. Check group changes between name resolution and login.

### 2. Finish the Playerbots compatibility review

The December 26 review covered 21 pull requests between the Playerbots revisions above.
The review found no additional protocol breakage. Two areas still need testing.

**Quest log.** In `BuildQuestEntries`, an empty filtered list can trigger a database query.
A bot with only active, unfinished quests should have an empty `COMPLETED` list. We still need
to reproduce whether an abandoned quest can reappear before the next save.

- [ ] With New RPG active, test 23, 24 and 25 quests. Compare live slots with `ALL`, `COMPLETED`
  and `INCOMPLETED` before and after abandoning a quest and again after saving.
- [ ] Test abandoning the last quest, reusing a slot and refreshing an open menu.
  Preserve the abandonment notice. Confirm the problem before changing the database fallback.

**Autogear.** On the staging revision reviewed, `Playerbots.RandomGearScoreRatio` can affect
item selection. The plan reports a target quality and item level. Record the actual server setting.

- [ ] Compare `0.5` and `1` in normal and reset modes. Check empty slots, shirt, tabard, bags
  and displayed results. **Reset only a disposable test bot whose equipment can be lost.**
- [ ] Build `worldserver` in a test checkout at the selected revisions and record warnings.
  Keep Playerbots read-only. Make compatibility changes in the Bridge or addon.

### 3. Run the combined in-game tests

| Area | Expected result or test |
| --- | --- |
| Questie-335 | Read snapshots with push off. With push on, check renewal, cancellation and leaving the group. |
| Quest permissions | Reading another account's grouped bot objectives grants no control over that bot. |
| Gathering | Check the bell, professions, range, combat and duplicates. Text and sound work without TomTom. |
| Inventory | Check exact bag contents, money, quest items, bulk sales and trades. |
| Movement | Test `Grind` and `Flee` during travel, unreachable destinations, teleports and instance changes. |
| Combat | Check attack holds, out-of-range heals, area damage avoidance and channelled spells. |
| Creation and maintenance | Check reagents after training, glyphs, full bags and Death Knight creation. |
| Groups and raids | Test pets and tanks in SSC, Gruul, Maiden, Hyjal and formation changes. |
| Interface | Test zero, one and several bots, `/reload`, reconnects, saved settings and Lua errors. |

For every run, record all four revisions, configuration, steps and results.
See the [debug runbook](DEBUG_RUNBOOK.md) for measurements to include when a test fails.

## Changes merged since the October 3 review

### Addon

- [#87](https://github.com/Wishmaster117/MultiBot-Chatless/pull/87) — merged the Chatless feature branch into `main`.
- [#91](https://github.com/Wishmaster117/MultiBot-Chatless/pull/91) [#93](https://github.com/Wishmaster117/MultiBot-Chatless/pull/93) [#94](https://github.com/Wishmaster117/MultiBot-Chatless/pull/94) [#100](https://github.com/Wishmaster117/MultiBot-Chatless/pull/100) [#101](https://github.com/Wishmaster117/MultiBot-Chatless/pull/101) [#106](https://github.com/Wishmaster117/MultiBot-Chatless/pull/106) — party counts, uncached items, inventory, sales and trades,
  including the “will not be traded” slot.
- [#95](https://github.com/Wishmaster117/MultiBot-Chatless/pull/95) [#96](https://github.com/Wishmaster117/MultiBot-Chatless/pull/96) [#97](https://github.com/Wishmaster117/MultiBot-Chatless/pull/97) — attack hold feedback, Discipline recognition, Creator errors and weapon enchants.
- [#99](https://github.com/Wishmaster117/MultiBot-Chatless/pull/99) — party gathering alerts and optional TomTom waypoints.
- [#102](https://github.com/Wishmaster117/MultiBot-Chatless/pull/102) [#103](https://github.com/Wishmaster117/MultiBot-Chatless/pull/103) [#104](https://github.com/Wishmaster117/MultiBot-Chatless/pull/104) [#105](https://github.com/Wishmaster117/MultiBot-Chatless/pull/105) — Itemus search, key bindings, bar sizing and raid loot candidates.
- [#107](https://github.com/Wishmaster117/MultiBot-Chatless/pull/107) [#109](https://github.com/Wishmaster117/MultiBot-Chatless/pull/109) [#110](https://github.com/Wishmaster117/MultiBot-Chatless/pull/110) [#111](https://github.com/Wishmaster117/MultiBot-Chatless/pull/111) — protected combat updates, bar locks, library loading and custom inspection windows.
- [#113](https://github.com/Wishmaster117/MultiBot-Chatless/pull/113) — clarified Always Loot behaviour for quest items in all eight locales.
- [#98](https://github.com/Wishmaster117/MultiBot-Chatless/pull/98) [#108](https://github.com/Wishmaster117/MultiBot-Chatless/pull/108) [#115](https://github.com/Wishmaster117/MultiBot-Chatless/pull/115) — lint checks, automated reviews, player guide and credits.

### Bridge

- [#41](https://github.com/Wishmaster117/mod-multibot-bridge/pull/41) [#46](https://github.com/Wishmaster117/mod-multibot-bridge/pull/46) [#53](https://github.com/Wishmaster117/mod-multibot-bridge/pull/53) [#57](https://github.com/Wishmaster117/mod-multibot-bridge/pull/57) [#63](https://github.com/Wishmaster117/mod-multibot-bridge/pull/63) — custom races, Playerbots configuration, Autogear, cooldowns and spell ranks.
- [#50](https://github.com/Wishmaster117/mod-multibot-bridge/pull/50) — equipment events and optional rotating file logs.
- [#58](https://github.com/Wishmaster117/mod-multibot-bridge/pull/58) [#59](https://github.com/Wishmaster117/mod-multibot-bridge/pull/59) [#64](https://github.com/Wishmaster117/mod-multibot-bridge/pull/64) [#65](https://github.com/Wishmaster117/mod-multibot-bridge/pull/65) [#67](https://github.com/Wishmaster117/mod-multibot-bridge/pull/67) [#70](https://github.com/Wishmaster117/mod-multibot-bridge/pull/70) — opening items, stack consolidation, inventory and money,
  vendor payments, trade and quest objective protection during sales.
- [#60](https://github.com/Wishmaster117/mod-multibot-bridge/pull/60) [#61](https://github.com/Wishmaster117/mod-multibot-bridge/pull/61) [#66](https://github.com/Wishmaster117/mod-multibot-bridge/pull/66) [#71](https://github.com/Wishmaster117/mod-multibot-bridge/pull/71) — attack holds, formations, permissions and travel interruption.
- [#62](https://github.com/Wishmaster117/mod-multibot-bridge/pull/62) [#68](https://github.com/Wishmaster117/mod-multibot-bridge/pull/68) [#69](https://github.com/Wishmaster117/mod-multibot-bridge/pull/69) — native Playerbots pet autocast initialization, loot advice and reagent initialization.
- [#54](https://github.com/Wishmaster117/mod-multibot-bridge/pull/54) [#38](https://github.com/Wishmaster117/mod-multibot-bridge/pull/38) — gathering alerts and quest tracking. Gathering alerts and live quest updates
  default to off. Individual quest snapshots remain available.
- [#72](https://github.com/Wishmaster117/mod-multibot-bridge/pull/72) — [server documentation][guide], configuration, integrations, protocol and permissions.

For [#38](https://github.com/Wishmaster117/mod-multibot-bridge/pull/38), the [Windows][win], [Linux][linux] and [macOS][mac] builds passed on test merge
`938dc1c` with fix `bead56f`. In-game testing remains outstanding.

## Chat behaviour and deferred work

- [ ] Resume the audit of active automatic calls, including `.account`. Replace useful technical
  messages with structured responses and localized client feedback.
- [ ] Preserve `SAY` messages, greetings and manual replies to `who`, `co ?`, `nc ?`,
  `ss ?`, `co ,?` and `nc ,?`.
- [ ] Check item trades. Removing the `tradePartner` / `autoDetected` fallback brought back
  `=== Inventory ===` whispers. Keep the filter until a replacement passes real trade timing tests.
- [ ] Reassess deferred work after inventory and sales changes. Check exact bank and guild bank
  withdrawals, `SOURCE_STALE`, `SELL_GREY` and moving the equipped bags themselves (`BAG_MOVE`).
- [ ] Follow up separately on [issue #19](https://github.com/Wishmaster117/MultiBot-Chatless/issues/19)
  for configurable pet autocast and [issue #3](https://github.com/Wishmaster117/MultiBot-Chatless/issues/3)
  for the automatic stats window. Bridge [#62](https://github.com/Wishmaster117/mod-multibot-bridge/pull/62) leaves the client configuration request open.
- [ ] Finish regression checks, record results and archive reports before revisiting external Beast Master integration.

## History and credits

The [October 3 audit summary][archives] covers earlier milestones, test results, archive checksums
and Jellypowered contribution references. Use the priorities above for current work.

The [project credits](../README.md#contributors) link recent contributions to their pull requests.
Keep merged changes, successful builds and in-game validation separate in future updates.

[addon]: https://github.com/Wishmaster117/MultiBot-Chatless/commit/95757f587d45fc20c930ef17d0b49070d702faf0
[bridge]: https://github.com/Wishmaster117/mod-multibot-bridge/commit/94b81dc9240e7e723c9bf3a3450f78a3d6bb89db
[archives]: AUDIT_HISTORY.md
[guide]: https://github.com/Wishmaster117/mod-multibot-bridge#documentation
[win]: https://github.com/Wishmaster117/mod-multibot-bridge/actions/runs/52319475796
[linux]: https://github.com/Wishmaster117/mod-multibot-bridge/actions/runs/52333053091
[mac]: https://github.com/Wishmaster117/mod-multibot-bridge/actions/runs/52333106933
