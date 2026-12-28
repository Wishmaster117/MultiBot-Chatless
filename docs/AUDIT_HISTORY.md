# MultiBot Chatless and Bridge — Audit history

[Current project roadmap](ROADMAP.md) · [Debug runbook](DEBUG_RUNBOOK.md)

This summary covers the project through October 3, 2026. The test results and checksums below
refer to historical revisions. See the roadmap for the current test plan.

## Milestones

| Date in 2026 | Work completed or reviewed |
| --- | --- |
| August 3–16 | Tested the client, bot state, strategy changes and item movement. |
| August 29–30 | Checked Friends and Favorites, alt presence, bot connections and group Follow, Stay and Attack orders. |
| September 3 | Reviewed Raidus layout application and safe removal of managed bots. |
| September 6 | Verified bulk group login and logout. Disconnecting bots preserves their group slots. |
| September 11–12 | Tested Flee, group recovery actions and RTSC orders. AEDM remained on the native spell path. |
| September 14 | Reviewed quest acceptance, NPC and object interactions, reward selection and reward policy. |
| September 15–17 | Checked Autogear limits, plan confirmation, localization and deferred window opening. |
| September 18 | Tested hunter pet control, taming, renaming, abandonment and temporary dismissal and recall. |
| September 19 | Checked spell casting and the spellbook ignore list. |
| September 20–22 | Verified trainer, outfit, rogue strategy, formation and crafting changes. |
| September 23 | Checked warlock stone creation, switching and removal while preserving unrelated enchants. |
| September 26 | Reviewed glyphs, bot recovery and quest feedback before the broader chat audit. |
| October 3 | Checked automatic chat traffic and reproduced the need for the trade inventory filter. |

## Behaviour to preserve

- Resolve lifecycle targets on the server. Keep each roster's display state independent.
  An offline group slot alone cannot authorize control of a character.
- Distinguish disconnecting a bot from removing a group member. Raidus removal requires a managed bot,
  appropriate group permissions and a target other than the group leader.
- Keep group commands limited to supported operations. Use server results for role selection and outcomes.
- Preserve manual bot replies and social messages. Automatic strategy refreshes, quest lists and PvP
  statistics moved away from several chat-based requests during the cleanup.
- The trade test reproduced unwanted `=== Inventory ===` whispers when the fallback based on
  `tradePartner` and `autoDetected` was removed. Restoring it stopped the spam. Record actual trade
  timing before changing this filter again.

## Historical revisions

| Snapshot | Addon | Bridge | Playerbots |
| --- | --- | --- | --- |
| September 3 | `af66f27a5e4c40d9115b48271bbd0e6216e6f256` | `6f10549f02ac6469697197c41d47cf5974a71590` | `b949b50bfcdd4fab937781bac2d7765e39330e4b` |
| September 23 | `36144e183686fa939f58f170a44bcfd21c198fac` | `49f8d9f7af64f33af43f8d0cab73515515e0cca9` | `7bae1b5c58c76a0aa20381155edc08096d1485b2` |
| October 3 | `c6dbaf2853460e66a44960dad96d9e836e2ffc30` | `868c1e85b11cd883e02c285459a894a76da7f581` | `037c01418b5d01506917a3db9b44fd56ac5f965c` |

The September 3 AzerothCore revision was `413bea61a85e20d9caef7d66fc601a661fdddd9d`.

## Contributions

[Jellypowered](https://github.com/Jellypowered) contributed work through
[addon PR #67](https://github.com/Wishmaster117/MultiBot-Chatless/pull/67) and
[Bridge PR #28](https://github.com/Wishmaster117/mod-multibot-bridge/pull/28).
The project also reviewed the following revisions and adapted selected changes.

### Initial work

- `13059a9f334d1e5aaa8560ab29a1814e48b07054`
- `7ff1347535be6d5a3256d933731c11c4b3f3b38e`
- `04061f084bd189487f1ac0e99892316146f1bea0`

### Extended branch of Jellypowered/mod-multibot-bridge

- `89da6a9dd15be77c3cbfe9be88a9885b632d606a`
- `40bc0e378b1723d746d3425d4ee0818fd01531c6`
- `7f9027faf6126bd2854d9f5e84f9a7fa82549077`

## Audit and checkpoint records

These are the filenames and SHA-256 digests recorded in the October 3 audit tables.
Use them to identify a matching local report or archive. The files themselves are separate from this guide.

| File | SHA-256 |
| --- | --- |
| `audit-multibot-warlock-final-global-v1-2026-09-23-191459.zip` | `4B1D1E59982469F3D444FC1D93F0018AC82B81AFBA07494E27BF57AC138427B1` |
| `checkpoint-multibot-warlock-final-v1-2026-09-23-191826.zip` | `78994886DBDB07A22E67AF3F8099B6A94FF034D9F20F4DA7D8226A5DAFF28CBD` |
| `audit-multibot-hunter-pet-h1-h2-h3-final-v1-2026-09-18-192853.zip` | `E4CFFD5763DA3C821830F188C9154E92B952C1AA96FCFC9CD99769300426EE26` |
| `checkpoint-multibot-hunter-pet-h1-h2-h3-v1-2026-09-18-193155.zip` | `1DFB038072ED1DC75C97334EF666162C14B526185DC52CADCFD49D7D1664D4FD` |
| `audit-multibot-autogear-ui-deferred-open-final-v1-2026-09-17-190701.zip` | `EA5F49B9ABFE74501D825704B16510F9B24AB6D879F043A1F44D43D24C00D0B9` |
| `audit-multibot-autogear-i18n-final-v1c-2026-09-15-161909.zip` | `996FE5B1C27EDA7AE91A0CA89B1FE188D6A76C75081118E3D1A89559E6E3EC4C` |
| `audit-multibot-rtsc-order-v1-final-v1c-2026-09-12-122116.zip` | `FDE1388AD4F297A1552CD64F2805DB20CFC97F6A6CBA0050F71B484DD40FD297` |
| `audit-multibot-bridge-compile-warnings-final-v1-2026-09-12-134628.zip` | `07BF5E6107A6C6198737FF5029FF65D9B183B019D327D8B699DA097DAAF60D35` |
| `audit-multibot-group-action-v1-final-v1c-2026-09-11-201814.zip` | `52B58083BF66E29B774ADECB17122EB9C54E56C19918B81F17DFAE12C487E0FF` |
| `audit-multibot-flee-closeout-docs-current-state-v1-2026-09-11-175432.zip` | `030F44635E435E41B5A056A77F5975B8F67A7785EF9BFB21536DD7423E32D16D` |
| `audit-multibot-creator-addclass-final-v1c-2026-09-06-040620.zip` | `601049B069D378410EDE6D8E13BCD5B1DA45786BA8E689B3C0FF1F3D4034D8C6` |
| `audit-multibot-units-lifecycle-legacy-cleanup-current-state-v1-2026-09-06-021846.zip` | `5C7829243DFD362901821D2708E39D76137EF512487E33957E59D742E249D689` |
| `audit-multibot-bulk-group-lifecycle-post-push-v1-2026-09-06-013903.zip` | `060586545D36CB4F608E1440593EB98E8F2A547006A9018BB0B853281B7AD2C5` |
| `audit-multibot-bulk-group-lifecycle-final-v1-2026-09-06-013117.zip` | `4B3D390A119B4B839C65C9EB4E5A66051F1A23D737D1C329535CF05063D73AB7` |
| `audit-multibot-bulk-lifecycle-post-azerothcore-playerbots-update-v1c-2026-09-06-012035.zip` | `52D40CAD2D39A113B48F62D0581ED8D47815EB1CC312611E23D07213D3A6A8AC` |
| `audit-multibot-bulk-lifecycle-playerbots-cleanup-v1-2026-09-05-234855.zip` | `74F9E0624528EC110B87A498638C9522A6419185935DAD11057347D6216DE46C` |
| `audit-multibot-bulk-lifecycle-add-remove-current-state-v1-2026-09-03-181704.zip` | `21E4AA5657777113401C6600D91FD919CBD31D810B5B9B31A64BACCFF3E3BAFB` |
| `audit-multibot-docs-post-bulk-roadmap-prior-audit-v1c-2026-09-06-015224.zip` | `1F43023051764733C5B692A793F0BCBBD8D00A8E41325EB5947558FCCD20C1B4` |
| `audit-multibot-lifecycle-docs-raidus-current-state-v1c-2026-09-03-164749.zip` | `CD60E456B2B2F4C4DA716238B52976B9BAE06F5C74F3C85C895A67806643C07A` |
| `audit-multibot-raidus-safe-group-remove-final-v1-2026-09-03-163047.zip` | `1E796B59DC113E10216BD948EA2F2CE17BDD32BACA24BC62616EAE991CEFE499` |
| `audit-multibot-lifecycle-remaining-playerbot-chat-paths-v1-2026-08-30-212756.zip` | `BEF78AEDA9F4F6486C66F359030E0AF42F2F96D96D5C063B9020D9DDC44861F9` |
| `audit-multibot-group-orders-post-push-manual-closure-v1-2026-08-30-210500.txt` | `DE6B8B7926F278ECEC80B084B5966CE5473D6865E388D1E61295EB5141504865` |
| `audit-multibot-follow-stay-final-pre-branch-v1c-2026-08-30-181420.zip` | `D0351714C289392B635CB68992AA31D043C17043C0111839884E6126333F11ED` |
| `audit-multibot-attack-selectors-bridge-migration-v1-2026-08-30-182703.zip` | `B69122E485CF725B1852A6AB3D7752A923E4A0366E0201617A99839DF9BD0202` |
| `audit-multibot-attack-wait-build-access-v2b-2026-08-30-184309.zip` | `702758ABD0AED5A485391EB23CF9D1FCE9C38977017BEA49B2A865828D797BDF` |
| `audit-multibot-group-orders-attack-final-pre-commit-v1-2026-08-30-195459.zip` | `BA45BC56CDD6B8392A6DB236340BEDA8D78AD4B2DBB6484C74CB064462F07F9F` |
| `audit-multibot-alt-roster-lifecycle-post-merge-v1-2026-08-30-143746.zip` | `4FCF642996BDC8B279155EF9018637AA44E4D83F1B0109CC4065A62441B91B8A` |
| `checkpoint-multibot-friends-favorites-lifecycle-v1-2026-08-29-232823.zip` | `CB90287ED1FCD7D808D83FD22607D1420061642F1478FDCA3278CF1C13271512` |
| `audit-multibot-item-move-drag-ghost-final-v1-2026-08-16-183942.zip` | `2F149A2CAE53FD839FB077C4E2E1298E389038AF4737F061EAC5E594D05D1C3A` |
| `audit-multibot-state-strategy-final-v1-2026-08-07-224000-2026-08-07-224709.zip` | `B00DBE597F554F9E20F2ABEFDC22097BC2A06DCDD3F07FD9F6522F98A7DF38DA` |
| `audit-multibot-runtime-tests-v1c-2026-08-03-203219.zip` | `44627A920618C747BD9EEB0384D118FFFA13157828677172E46A642436677CB5` |
| `audit-multibot-g3-final-current-state-v1b-2026-10-03-162533.zip` | `275F94433E7D703A7911FBC26D5F37A082D7D0A4BF72E5C9E97AF851B13D307F` |
| `audit-multibot-g4b-final-current-state-v1-2026-10-03-165349.zip` | `CCE430EE2923425E38E6FF0BCE05655B90625130E353DA332EAD9F4F69EF0F06` |
| `audit-multibot-g4f2-final-current-state-v1-2026-10-03-192017.zip` | `DFC9F2E0EBE3B1097BEA98781872E24518057FE045F8933BDA8E25C527A754B0` |
| `checkpoint-multibot-g4f2-final-v1-2026-10-03-192017.zip` | `0485E70220BA1025796327D0CE5EF2EBA8DC18B0C5E582F8DFCC4C08565D6470` |
| `audit-multibot-g4g-trade-autodetect-necessity-v1b-2026-10-03-192832.zip` | `0BD6EEBC72CCF601D451BA0A80D16095033CC4E993DBB66A8BD11CA2BBB8AD57` |
