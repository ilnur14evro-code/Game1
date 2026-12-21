# Game1 — multi-agent delivery plan (resource-aware)

Status: proposed workflow for implementation, not evidence that agents have run. Baseline: main as inspected 2026-12-21. Design phases 1–8 are complete; implementation is a single Godot street prototype.

## Operating model
- 1 coordinator/reviewer, 3 specialist roles (platform/saves; gameplay/economy; art/UX/performance). Only 1–2 implementation roles run concurrently, on independent issues.
- Start from AGENTS.md, docs/DESIGN_INDEX.md, docs/DESIGN_PROGRESS.md, docs/DEVELOPMENT_ROADMAP.md, docs/IMPLEMENTATION_GUIDE.md, docs/balance/BALANCE_MASTER.md. Read only the target system docs thereafter.
- Respect approved decisions: standalone offline Android FPS PvE; no autonomous persistent world, no STALKER/factions, no online/PvP/monetization; loot frozen per raid; first-person separate hideout; physical traders with 3 loyalty conditions; bosses hostile; no involuntary wipes.
- One issue per measurable deliverable, one branch and PR per issue. Never push to main directly. Each PR lists affected files, tests run, untested phone checks, migration impact, and rollback.
- CI tests on pull requests; signed release builds only from protected main/release tags. Group related commits into one user-testing APK. Do not equate exported APK with successful phone test.
- Resume from verified issue/PR and commit SHA. Avoid repeating research, large full-repo dumps, re-generating unchanged art or running full simulations for small edits.
- All changes affecting ownership, loot, trader transactions, rewards, wipe or saves require focused automated tests and independent review before merge. Fail-closed on duplicate claims.

## Escalation strategy
Low / Instant for simple documentation, issue triage, data entry and small isolated fixes.
Medium for modular GDScript implementation, unit tests, deterministic generators, UI wiring.
High for save migrations, atomic item/reward accounting, cross-system integration and critical regressions.
Extra High only when a specific high-risk problem remains unresolved after targeted tests or when reviewing a major architectural change.
No background agent is assumed running; roles are task assignments to sessions/Codex work, not a deployed system.

## Gates / issue roadmap
0.1a (platform): Audit and fix APK signing: current workflow regenerates a keystore each run. Stable secrets-backed signing, versionCode increase, controlled export. Don't publish upgrade claims until signed APK update is actually tested. No keys committed.
0.1b (platform): Versioned profile format, atomic saves, rollback/backup and profile migration tests including interrupted write.
0.1c (UX): Start menu, options, pause, two-finger movement/look, HUD and lifecycle restore.
Gate 0.1: CI verified and real phone install/update + persistence evidenced.

0.2a (gameplay): Single raid transaction and inventory ownership model: item IDs, raid origin, found-in-raid flag, secure storage, successful extraction versus death. Unit tests.
0.2b (gameplay): First-person hideout, physical Doctor trader, stash, initial quest; no raid NPC life outside current map.
0.2c (world/art): One optimized Village raid with loot points, exits and interaction affordances; reuse available assets.
Gate 0.2: Doctor quest → Village → loot → extraction → one-time reward and purchase; repeat with death, process kill and zero funds.

0.3: Combat, hostile NPC/boss, damage/health, inventory protection, mobile HUD tuning; capture warm-phone P95/P99.
0.4: Four maps, cross-map transitions preserving raid state, no respawn loot, process interruption and backup tests.
0.6: Ten maps, eight traders, 16 hideout functions, loyalty, catalog, crafting and skills.
0.8: Full content/quests, balance verification on concrete item/routes, performance and UX; don't confuse planning simulations with phone measurements.
1.0: Migration, backup/export/import, voluntary wipes, offline regression, signing/upgrade testing, long runs, release blockers resolved.

## Coordination / conflict policy
- The coordinator assigns a clear owning agent and file list per issue.
- Parallel work only when files and contracts do not overlap; e.g. UX prototype and data catalog validation.
- Never have gameplay and platform agents independently mutate item ownership, profile serialization, quest reward or currency contract.
- Shared contracts proposed in one PR, reviewed and merged before dependent agents start.
- Coordinator checks CI, QA evidence and design constraints, then merges serially.
- No new APK for minor text or model changes; releases happen at gates.

## Consumption controls
- State handoff <= 1500 words: issue, baseline SHA, decisions, changed files, tests and remaining blockers.
- Read file paths and relevant hunks instead of entire repo; run Godot headless validation on each changed system, full Android build only at merge gates.
- Escalate model effort after reproducible failure, not on all routine tasks.
- Actual subscription/agent quotas and token savings depend on product limits; no guaranteed percentage.
