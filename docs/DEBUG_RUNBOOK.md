# MultiBot Chatless — Debug runbook

Use `/mbdebug` in MultiBot 4.0 for WoW 3.3.5a to isolate a problem, measure activity and
collect a reproducible report. All diagnostic flags are off by default.

[Project roadmap](ROADMAP.md) · [Raidus guide](RAIDUS_GUIDE.md)

## Reproduce a problem

1. Record the group composition, number of bots and action you want to test.
2. Run `/reload` followed by `/mbdebug all off`. Reproduce the problem once with diagnostics off.
3. Enable just the relevant subsystem. For a bot list problem, run `/mbdebug on roster`.
4. Repeat the same steps. Note the time, the first unexpected message and any Lua error.
5. Save your results **before** resetting counters or reloading the interface.
6. Run `/mbdebug all off` and check the result with `/mbdebug list`.

Enter one command at a time in chat. Command names are the same in every client language.

## Commands

| Command | Effect |
| --- | --- |
| `/mbdebug list` | Show each subsystem and its current state. |
| `/mbdebug on roster` | Enable roster diagnostics. |
| `/mbdebug off roster` | Disable roster diagnostics. |
| `/mbdebug toggle roster` | Switch roster diagnostics on or off. |
| `/mbdebug all on` | Enable all flags. Use only for short tests. |
| `/mbdebug all off` | Disable all flags. |
| `/mbdebug counters` | Show up to 25 counters sorted by name. |
| `/mbdebug counters reset` | Clear accumulated values. |
| `/mbdebug enchant` | Ask the Bridge to inspect the targeted bot's weapon enchants. |
| `/mbdebug enchant Mira` | Inspect a named bot. Replace Mira with the bot's name. |

For `on`, `off` and `toggle`, substitute any of these names for `roster`.

| Subsystem | What to investigate |
| --- | --- |
| `core` | General addon behaviour |
| `options` | Interface settings |
| `scheduler` | Deferred calls and timers |
| `roster` | Bot presence and character lists |
| `quests` | Quest tracking |
| `spellbook` | Spellbook actions |
| `migration` | Saved data migration |
| `perf` | Performance counters |

The `enchant` command requires a compatible, connected Bridge. If it fails, check your target,
the bot name and the server connection before retrying.

## Measure a slowdown

Choose a two-to-five-minute test window. Keep the same group and repeat the same actions
in each run, such as opening the roster, refreshing it and inspecting a bot's inventory.

```text
/mbdebug all off
/mbdebug on perf
/mbdebug counters reset
```

Run the scenario, then enter `/mbdebug counters`. Copy the output or take a screenshot.
Counters accumulate while `perf` is enabled. The suffix `... +N` means more counters exist
beyond the first 25 displayed.

| Counter | Interpretation |
| --- | --- |
| `events.total` | Events received during the test. |
| `handler.onupdate.calls` | Number of update loop calls. |
| `handler.onupdate.elapsed` | Sum of intervals between updates. Use a profiler to measure handler CPU time. |
| `throttle.enqueued` and `throttle.sent` | Commands queued and sent. |

If more commands were queued than sent, check again after a few idle seconds.
A temporary gap during a burst can be normal. Reset the counters between runs and compare equal time windows.

## Check chat output

Briefly enable `/mbdebug on core` and repeat the action that triggers the messages.
Some diagnostics limit repeated output by key, so visible lines can undercount actual calls.
Turn diagnostics off and repeat the test.

Distinguish automatic technical messages from expected replies to manual commands.
For example, `who` and `ss ?` should still receive their usual replies.

## Finish and report

Once you have saved the results, run these commands.

```text
/mbdebug all off
/mbdebug counters reset
/mbdebug list
```

When [reporting an issue](https://github.com/Wishmaster117/MultiBot-Chatless/issues), include
the client, addon and Bridge versions, server revisions if known, exact steps, expected behaviour
and actual result. Add the enabled flags, test duration, counter output and first Lua error.
Redact personal information from screenshots and logs.

For server-side issues, see [Bridge logging and diagnostics][logs].

[logs]: https://github.com/Wishmaster117/mod-multibot-bridge/blob/main/docs/CONFIGURATION.md#collect-diagnostics
