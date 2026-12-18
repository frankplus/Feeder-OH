# Feeder: the run on record

Generated 2026-12-18 00:17 UTC by `factory report` from the sessions' records, the verifications' evidence and the port's state in `/home/francesco/Desktop/oniro/oniro_apps/feeder-OH`. Every figure is read from a record; what no record holds is listed at the end. Times are UTC.

## Sessions (9)

**$3.68; 2 h 43 min of work, and 1 min of a turn still running; 1196 model call(s), and 150 by sub-agents.**

| Session | Started | Worked | Model calls | Sub-agents | Cost | In the model | In tools | Lines |
|---|---|---|---|---|---|---|---|---|
| Jxmhik6p | 2026-12-17 17:23 | 24 min in 6 turn(s) | 124 | none | $0.26 | 23 min | 11 min | +0 −0 |
| Di1IE6PU | 2026-12-17 18:46 | 28 min in 13 turn(s) | 267 | 3 (115 calls) | $1.69 | 40 min | 10 min | +0 −0 |
| HqvdWh4Z | 2026-12-17 19:58 | 12 min in 2 turn(s) | 104 | 1 (30 calls) | $0.36 | 15 min | 2 min | +0 −0 |
| sSGf8LkG | 2026-12-17 20:10 | 45 min in 2 turn(s) | 149 | none | $0.26 | 45 min | 33 min | +0 −0 |
| 8mWIRgdb | 2026-12-17 20:55 | 11 min in 3 turn(s) | 114 | 2 (5 calls) | $0.34 | 12 min | 2 min | +0 −0 |
| KhfYyzAu | 2026-12-17 21:17 | 1 min in 1 turn(s) | 7 | none | $0.01 | 1 min | 14 s | +0 −0 |
| 87pihwLq | 2026-12-17 21:17 | 14 min in 8 turn(s) | 113 | none | $0.23 | 14 min | 6 min | +0 −0 |
| PQd2o0Ka | 2026-12-17 22:27 | 18 min in 4 turn(s) | 191 | none | $0.40 | 18 min | 4 min | +0 −0 |
| zb4HRm8o | 2026-12-17 23:40 | 11 min in 2 turn(s), 1 min running | 127 | none | $0.12 | 12 min | 6 min | +0 −0 |

| Model | Calls | Read from cache | Written to cache | Input | Output | Cost |
|---|---|---|---|---|---|---|
| openrouter/deepseek/deepseek-v4.1-flash | 1346 | 203.2 M | 0 | 3.29 M | 953 k | $3.68 |

Cost, tokens and the time in the model and in tools are OpenCode's own account of each session, sub-agents included. Calls are counted from the sessions' records, each reply once. "Worked" is the turns the harness timed: the time the agent waited for a person is not in it. Of an OpenCode session, the reasoning tokens are counted with the output.

## Verifications (33)

**16 whole, 12 of some flows, 4 of the unit tests alone, 1 that did not finish; 3 h 37 min on the device.**

| Run | Kind | Result | Time | Failed | Score |
|---|---|---|---|---|---|
| 20261217-190642 | whole | FAILED | 6 min | 5 | 0.651 |
| 20261217-191600 | some flows | FAILED | 2 min | 1 |  |
| 20261217-191834 | unit tests | nothing failed | 28 s | 0 |  |
| 20261217-191908 | whole | nothing failed | 5 min | 0 | 0.694 |
| 20261217-192648 | whole (23 of 24 flows replayed) | nothing failed | 5 min | 0 | 0.704 |
| 20261217-193356 | some flows | nothing failed | 3 min | 0 |  |
| 20261217-193755 | some flows | nothing failed | 3 min | 0 |  |
| 20261217-194253 | some flows | nothing failed | 3 min | 0 |  |
| 20261217-194606 | whole (23 of 24 flows replayed) | nothing failed | 5 min | 0 | 0.704 |
| 20261217-195259 | whole | nothing failed | 5 min | 0 | 0.704 |
| 20261217-201013 | whole | FAILED | 6 min | 28 | 0.313 |
| 20261217-201140 | did not finish | ? | ? | ? |  |
| 20261217-201505 | whole | FAILED | 8 min | 2 | 0.345 |
| 20261217-202856 | some flows | nothing failed | 1 min | 0 |  |
| 20261217-203006 | whole | FAILED | 8 min | 3 | 0.695 |
| 20261217-204007 | whole | nothing failed | 8 min | 0 | 0.704 |
| 20261217-212129 | some flows | FAILED | 6 min | 2 |  |
| 20261217-212857 | some flows | nothing failed | 3 min | 0 |  |
| 20261217-213200 | whole | FAILED | 13 min | 1 | 0.707 |
| 20261217-214511 | unit tests | nothing failed | 20 s | 0 |  |
| 20261217-214624 | whole | nothing failed | 13 min | 0 | 0.711 |
| 20261217-220023 | whole | FAILED | 13 min | 2 | 0.704 |
| 20261217-221352 | whole | nothing failed | 13 min | 0 | 0.711 |
| 20261217-223848 | unit tests | FAILED | 1 min | 1 |  |
| 20261217-223940 | unit tests | nothing failed | 19 s | 0 |  |
| 20261217-224005 | some flows | nothing failed | 14 min | 0 |  |
| 20261217-225443 | whole | FAILED | 22 min | 1 | 0.716 |
| 20261217-231724 | some flows | nothing failed | 1 min | 0 |  |
| 20261217-231818 | whole | nothing failed | 22 min | 0 | 0.721 |
| 20261217-234637 | some flows | FAILED | 2 min | 1 |  |
| 20261217-234915 | some flows | nothing failed | 2 min | 0 |  |
| 20261217-235109 | some flows | nothing failed | 2 min | 0 |  |
| 20261217-235330 | whole | nothing failed | 22 min | 0 | 0.723 |

Now: green: verified 2026-12-17T23:53:31.014Z: nothing failed

## Result

- Score of the last whole verification (2026-12-17 23:53): deterministic 0.723 (M1 1.00, M2 1.00, M3 1.00, M4 1.00, M5 0.02, M6 n/a, M7 0.25), as that run recorded it.
- Quality: Q 0.932 (identity 1.00, strings 0.95, style 1.00, dark 1.00, contrast 0.98, labels 0.43, tests 1.00, size 0.91, visual n/a).
- Unit tests: 33 of 33 cases passed in 7 suite(s).
- Scope: 17 of 17 features in scope verified (all 4 parts accounted for); 6 later.

## Questions to the developer (5)

1 answered, 4 open (the work went on with each default); the agent stopped to wait for 0.

- **Q1** (answered): The recording of the original ends at s10: the system asks for a permission ("Allow Feeder to send you notifications?"): grant it on the device, as a user would. A person can do that step on the devic… Answer: done: 1 state(s) recorded after it.
- **Q2** (open): The original adds its own 'Feeder News' feed (https://news.nononsenseapps.com/index.atom, its changelog) on a fresh install and syncs it live. That feed's articles change between runs, and on a device… Meanwhile: the port does not add its own Feeder News feed; the empty state and every seeded flow stay on the fixed test feeds only.
- **Q3** (open): FeedList's bar action opens Add feed but is drawn with a magnifier. The original does exactly this: the recorded home screen (s01) names the same bar action "Search" and it opens the add-a-feed screen… Meanwhile: the search icon stays: the port copies the original's bar, where that action is the search for a feed.
- **Q4** (open): The original's OPML import picks a file with the system file picker (SAF), then shows what the file holds with OK/Cancel; the port's OPML import screen asks for an OPML URL instead, and its export wri… Meanwhile: Keep the URL field and the fixed export path: the round trip is otherwise checked against the original (see .factory/opml-roundtrip/), and it keeps the OPML flo.
- **Q5** (open): V13: The judge wants the original's 'Notify for new items' row (with the permission hint) after 'Preferred dark theme'. That row is the notifications feature, which the scope places in slice 5 and say… Meanwhile: the row is left out until slice 5 (notifications), as the scope says; the rest of the Settings screen matches the original.

## The vision judge

6 session(s), $1.08 (not part of the sessions' cost above).

## Not on record

- The time of 1 verification(s) that left no record (stopped, or ended before the walk): 20261217-201140.
- How long the agent waited for something (a build, a walk, a person): the sessions record the time in the model and in tools, not what a tool call waited for.

---

## The last session's own account (slice 5, notifications)

Slice 5 was the last of five. It added per-feed new-article notifications: `model/Notifications.ets`, an
`items.notified` column (DB v4), `FeedStore.notifyNewArticles()` called at the end of every sync, the
"Notify for new items" row and per-feed dialog on Settings, F54/F55 in the spec and a unit test. The whole
verification then passed (63 flows, 33 tests, 17/17 features; Settings judge 0 findings).

**What the commands cost me most.** The whole `factory verify` (~20–22 min here, seeded) is the single most
expensive thing, and it is unavoidable: the seed replays 37 flows and the walker photographs every page. The
second cost was a mistake of mine: I disabled the app's notification permission with `anm setting` while probing
the device, and `requestEnableNotification` is one-shot — after a refusal it throws `1600004` and never shows the
dialog again. That cost two scoped verifies (`--only F54,F55`, then `--only F55`) to find and then prove the
fix (`anm setting -e …:1`). `factory check` (seconds) and `factory spec check` (no device) were cheap and both
caught real problems, and should be run before every device run.

**What they said least, or got wrong.**
- `factory scope brief --slice 5` said the recorded `s10` "is the notification-permission prompt itself"; it is
  actually the Settings screen scrolled to the top, showing the "Notify for new items" row and the denial hint.
  The row's wanted ids were right; the claim about the state was not.
- Nothing told me that the `system notifications` observer sees only what `anm dump` prints — `Id`, `Label`,
  `SlotType`, `DeliveryTime`, no title or text — so the matchable text has to be put in the notification's
  `label`. I found this by reading `packages/factory-tools/src/observers/system.ts`; the spec guide's one-line
  description does not say it, and the first F55 design (matching the feed title in the body) would have failed.
- Nothing in the guides mentions the walker's **Allow** mechanism (it taps a `Button` labelled `Allow` in another
  bundle's window); the brief only says "the walker allows a system prompt". It works (`fpoint-F54.s0.recover.flow.json`
  is the Allow tap), but one only learns the rule by reading `walk.ts`.
- `factory check` reported 130 warnings and the `[hardcoded_string]`/`[code_quality]` findings without saying
  which are pre-existing. My one real new finding (`[silent-catch]`) sat among old ones with no `new/old` label;
  I had to know the file to tell.
- The M7 layout signal (which texts paired, which are missing) is the thing the judge reacts to, but
  `factory verify`'s stdout does not show it — it is only in `.factory/verify/last.json` under `score.metrics`,
  so reading it costs an extra command and a context window.

**What I would change in them first.**
1. Print the M7 pairing (and its missing/extra texts per screen) at the end of `factory verify`, next to the
   score; it is the most actionable line the factory produces and it is currently buried in JSON.
2. Mark each `factory check`/`factory score` finding as **new** or **pre-existing** against the committed tree,
   so an agent sees what its change caused.
3. Put the observer field limits (`anm dump` prints only Id/Label/SlotType/DeliveryTime; a reminder line, a form
   line) and the walker's Allow-button rule in `factory spec guide`, where a spec author reads.
4. Give `factory verify` a documented, idempotent way to prepare app-level permission state (a notification
   enable, a runtime permission) — or at least name `--device-setup` in `factory spec guide`, since a flow that
   needs a permission currently cannot be made to stand on a device whose prompt was once refused.
5. Generate `factory scope brief`'s prose from the recorded state's actual elements rather than the agent's note
   ("s10 is the permission prompt"), so a later slice is not told something false about its reference.
