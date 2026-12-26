---
description: "Task list for feature 010: Zero-Gap Verified Closure"
---

# Tasks: Zero-Gap Verified Closure

**Input**: Design documents from `specs/010-zero-gap-verified-closure/`
**Prerequisites**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md),
[data-model.md](data-model.md), [contracts/](contracts/), [quickstart.md](quickstart.md)

> **For agentic workers:** REQUIRED — implement ONLY through `/speckit-superspec-execute` with the
> superpowers skills engaged (`subagent-driven-development`, `test-driven-development`,
> `systematic-debugging`, `verification-before-completion`, `requesting-code-review`). Operator
> directive 2026-09-25. Do not hand-implement tasks in the main loop.

**Tests**: REQUIRED here (the spec demands machine evidence). Every code task is `[TDD]`: write the
failing test, run it and CAPTURE the failure, implement, run and CAPTURE the pass. A `[TDD]` task
without a captured RED is not done.

**Organization**: grouped by user story; the register (US1) is the MVP and comes first.

## Format: `[ID] [markers] [Story] Description — files`

- **[P]** parallel (different files, no dependency) · **[TDD]** RED→GREEN→REFACTOR ·
  **[REVIEW]** independent review (a different agent, per §11.4.209) before dependents start ·
  **[SUBAGENT]** may be dispatched to a subagent.
- Paths are repository-relative. New `scripts/*.sh` MUST be registered in `scripts/check-registry.tsv`
  with a `--prove-failure` proof in the same task (repo rule R5).

## Global Constraints (every task's requirements include these)

- Exit codes are three-valued everywhere: **0** holds, **1** violated, **2** could not determine;
  a 2 is never a pass and a finding (1) outranks an undetermined (2).
- No new third-party dependency; reuse `docs/workable_items.db`, `_tools/workable-items`,
  `scripts/check-registry.tsv`, `scripts/verify-claim-ledger.sh`, and the constitution's recorder
  (`submodules/constitution/scripts/gates/lib/execution_record.sh`), chain verifier
  (`submodules/constitution/submodules/continuum/cmd/continuum-integrity` (Go source; the chain gate builds it with `go build` into `$TMP`)) and chain gates.
- Schema changes are ADDITIVE only (§11.4.93); never edit the constitution submodule or any
  third-party gitlink; never force-push; stage EXPLICIT paths only (never `git add -A` / `.`).
- Sweeps and the daily job never write tracked files; mutation proofs run on throwaway COPIES,
  never on shipped source; no private content is copied into any public file (paths only).
- Every evidence record states its population (`source`|`process`|`wire`), the exact command and a
  before/after state fingerprint; a moving tree yields rc 2, never a verdict.
- Operator-owned actions (package installs, provider settings, timer installation, submodule bumps,
  oomd protection, deploys) are QUEUED as `Operator-blocked` with the exact command — never done unasked.
- No guessing language in any produced record; every figure carries the command that produced it.
- Host safety: ≤60% RAM (`MemoryMax=16G`), thread-limit check before parallelism, no host
  suspend/reboot, one heavy job at a time.

- **Default RED for class/gate tasks**: a planted fixture yields rc 1 and the failure output is
  captured before any implementation. New directories (`_tests/fixtures/zero-gap/`, `docs/zero-gap/`,
  `ops/systemd/`) are CREATED by the task that first needs them.
- **Push path is serialised**: T040 → T041 → T065 are the only tasks that touch
  `scripts/pre-push-gates.sh`; test with `bash scripts/pre-push-gates.sh` directly (whether
  `git push --dry-run` runs the hook is UNCONFIRMED).
- **Captured outputs are path-normalised** and pass `bash scripts/audit-hardcoded-paths.sh` before commit.

## Review Focus (inputs the spec implies but no single task exercises)

1. An evidence store that is empty, absent or truncated mid-walk → REFUSE (rc 2), never intact.
2. A sweep class whose population enumerates to zero items → COULD-NOT-INSPECT / gap, never clean.
3. Two agents editing the tree during a run → UNSTABLE (rc 2); a fix that lands mid-run is not evidence.
4. A closed item whose fix is reverted → reopen-pending queued; the tracked register is untouched by the job.
5. A check that passes on both pre-fix and post-fix state (a hollow check) → closure refused (RED required).
6. A record containing a credential, guessing language, or private text → FR-020 gate fails the release.
7. A snapshot made with hardlinks lets an in-place writer alter the LIVE tree → snapshots are real copies, and T012's prover asserts the live tree is byte-identical before and after.
8. Date-dependent rules (recheck, plan_due) evaluated against `--as-of`, so repeats stay identical.

---

## Phase 1: Setup — resolve the unknowns the plan deferred

**Purpose**: turn every UNCONFIRMED in research.md into a measured fact BEFORE design work depends on it.

- [x] T001 [P] [SUBAGENT] Run the constitution's chain attack corpus and determine whether
  `continuum-integrity` can read a store shaped like `contracts/evidence-record.schema.json`; write the
  finding (and, if shapes differ, the adaptation on OUR side) into an addendum at the end of
  `specs/010-zero-gap-verified-closure/research.md`. Files: `submodules/constitution/scripts/gates/cm_chain_integrity_detects_alteration.sh`, `submodules/constitution/submodules/continuum/cmd/continuum-integrity` (Go source; the chain gate builds it with `go build` into `$TMP`).
- [x] T002 [P] [SUBAGENT] On a COPY of `docs/workable_items.db` in scratch, apply the planned additive
  columns and the `item_verdicts` table, then run the canonical validator
  (`submodules/constitution/scripts/workable-items/bin/workable-items-linux validate`, G6 of
  `scripts/verify-workable-items.sh`); record whether it tolerates them. Addendum in research.md.
- [x] T003 [P] Re-measure `bash scripts/verify-check-registry.sh --run-proofs` wall time and peak RSS on
  a quiet tree under `systemd-run --user --scope -p MemoryMax=16G`; accept or reject the 3 h ceiling in
  plan.md Performance Goals with the figures.
- [x] T004 [P] Decide extend-vs-sibling for the SIGPIPE idiom check: read
  `scripts/verify-shell-continuations.sh`; record the decision and evidence in research.md.
- [x] T005 Capture the pre-implementation baseline: `docs/workable_items.db` sha256, `git rev-parse` of
  every gitlink, and the output of `verify-workable-items.sh`, `verify-claim-ledger.sh`,
  `verify-manifest-pins.sh` into `specs/010-zero-gap-verified-closure/baseline/` (small text files, absolute paths normalised to `<repo>`; run `bash scripts/audit-hardcoded-paths.sh` before committing).

**Checkpoint**: every UNCONFIRMED is now measured or converted into a named task; T007's schema is final.

---

## Phase 2: Foundational (blocks every user story)

**Purpose**: the store, its validator and the shared libraries.

- [x] T010 [P] [TDD] (FIRST in this phase — T006–T008 consume it) Fixture corpus: CREATE golden-good and golden-bad registers plus a frozen-cycle fixture in
  `_tests/fixtures/zero-gap/registers/`; used by T007/T008 and by every later prover.
- [x] T006 [TDD] Additive schema migration `gap migrate` (idempotent, `--dry-run`): columns
  `kind, category, disposition, classification_reason, classification_owner, classification_recheck,
  plan_due, research_ref, measurable_target, recurrence_of, reopens_count, cycle, sweep_class,
  first_seen_fingerprint` on `items` and add-on table `item_verdicts` per data-model.md. Files:
  `_tools/workable-items/internal/wi/gapschema.go`, `_tools/workable-items/internal/wi/gapschema_test.go`, `_tools/workable-items/main.go`.
  RED: migrating twice changes nothing on the second run; an `item_verdicts` row whose `item_id` does not exist is rejected by a NEW validator rule V-G12 (T002's review showed the tables accept an orphan today); a migrated DB still opens under the canonical tool.  _Covers: FR-002._
- [x] T007 [TDD] Validator rules V-G1..V-G10 with `--as-of`, one RED test and one mutation each
  (contracts/register-cli.md): `_tools/workable-items/internal/wi/validate_gap.go`, `validate_gap_test.go`.
  Includes the closed severity/category/kind sets and the four classification reasons; refuses
  `accepted-as-is`; rejects any item-set change in a frozen cycle; **V-G11**: every `Operator-blocked`
  item has `operator_block_details` listing unblock options AND the cost of each (FR-009).  _Covers: FR-002, FR-006, FR-008, FR-009, FR-025, FR-026, SC-003, SC-011._
- [x] T008 [TDD] `gap` subcommands `add, classify, close, reopen, link, apply-queue, freeze, summary`
  (`--json` byte-stable for an unchanged DB): `_tools/workable-items/internal/wi/gapcmd.go`, `gapcmd_test.go`,
  `_tools/workable-items/main.go`. RED first: `close` exits 1 unless RED+GREEN evidence for the same
  check id, an `item_verdicts` row from a different actor, a review verdict, a closure check authored
  by someone other than the fixer, and `research_ref` all exist. The review verdict is stored in `item_verdicts` with `role='reviewer'` (never `item_history`).  _Covers: FR-002, FR-006, FR-007, FR-008, FR-022, FR-024._
- [x] T009 [REVIEW] Independent review of T006–T008 (schema additivity, canon vocabulary conflicts,
  determinism of `summary`). Blocks T010+ consumers.
- ~~T011~~ **Withdrawn and moved to the T047 governance wave** (review finding): closing G4 before the register exists would skip this list's own closure rules, and `seed-roster` only copies existing rows.
- [x] T012 [TDD] Shared library `scripts/zero-gap-lib.sh`: sha256 state fingerprint over a
  (path, blob-sha) population taken before AND after a check; UNSTABLE ⇒ rc 2; three-valued helpers;
  deterministic sorting. Register as an `exempt` library row with its reason. Prover
  `scripts/zero-gap-lib.sh --prove-failure` (mutating a file mid-run must yield rc 2).  _Covers: FR-012._
- [x] T013 [TDD] Evidence adapter `scripts/zero-gap-evidence.sh`: wraps the constitution recorder and emits TWO files — a verifier-native chain file (9 fields, genesis `""`, via upstream `chain.ExecRow.ToRecord`, which is library-only: T013 therefore includes a small Go shim `_tools/zero-gap-chain/` (imports the nested `continuum` chain package; the caller computes `PrevDigest` with `chain.Digest`; `ToRecord` needs a canonical-decimal STRING `exit_status` and records only `argv[0]` as `command`)) and a sidecar bound by `artifact_path = sha256:<sidecar line>` (T001 finding);
  adds `item_id, check_id, fingerprints, population_kind, outcome, verdict_role`, redacts streams
  before write, validates every record against `contracts/evidence-record.schema.json`.  _Covers: FR-014._
- [x] T014 [TDD] Evidence chain + anchor (the adapter re-hashes every sidecar line against the chain's `artifact_path` —
  the verifier never reads the sidecar): seal records into an append-only chain; write the anchor with
  `continuum-integrity anchor write` in its upstream format (`{head_digest, entry_count, anchor_strength}`,
  our honest value `policy`); a git-history verifier asserts PER-COMMIT forward-only (entry_count never drops;
  each earlier head_digest equals the digest of the chain record at that position). RED: the constitution attack
  corpus (mutation, deletion, reorder, absent store, unwalkable chain ⇒ REFUSE; healthy ⇒ PASS; tail-truncation
  and delete+re-chain ⇒ caught ONLY by the anchor) PLUS the sidecar attacks and invariants listed in
  data-model.md "Adapter invariants". Files: `scripts/zero-gap-evidence-chain.sh`.  _Covers: FR-016._
- [x] T015 [REVIEW] Independent review of T012–T014, including the honest-strength wording of the anchor.
- [x] T016 Register T012–T014's scripts and library in `scripts/check-registry.tsv` (R5) with paired
  proofs; `bash scripts/verify-check-registry.sh` must stay exit 0. EVERY later script task registers
  its own row in its own task (R5 fails the registry the moment an unregistered `*.sh` appears).  _Covers: FR-013._

**Checkpoint**: store, validator, fingerprint, evidence chain and their proofs are green — user stories may start.

---

## Phase 3: User Story 1 — one complete, machine-derived register (P1) 🎯 MVP

Each class task T019–T034 owns ONLY `scripts/zero-gap-class-<id>.sh` plus its corpus under
`_tests/fixtures/zero-gap/<id>/`; its `docs/zero-gap/sweep-classes.tsv` row was pre-seeded by T017, and its
`scripts/check-registry.tsv` row is APPENDED by the class task itself as exactly one line (the command is in
`docs/zero-gap/README.md` "Registering a class"). Class implementers never stage or commit anything; the
controller makes ONE commit for the whole class wave once every script and row exist and
`bash scripts/verify-check-registry.sh` exits 0.

**Goal**: one deterministic sweep that produces the register, states each class's recall, and lists
what it could not inspect.
**Independent Test**: two sweeps on an unchanged fingerprinted state are byte-identical; a planted
defect per class appears; an uninspectable part is listed, never clean.

- [x] T017 [TDD] [US1] (pre-seeds ALL class rows in `docs/zero-gap/sweep-classes.tsv`; registry rows cannot be pre-seeded for scripts that do not exist yet (R3/R2 fail, measured), so each class task appends its own one-line `scripts/check-registry.tsv` row, nobody stages, and the controller makes one wave commit) Runner `scripts/zero-gap-sweep.sh` per `contracts/sweep-runner.md`
  (`--class --json --out --expect-fingerprint --prove-failure`; findings sorted; per-class table;
  fingerprint pair; `COULD-NOT-INSPECT` lines) and the data file `docs/zero-gap/sweep-classes.tsv`
  (schema in data-model.md). RED: an empty class list, a missing entrypoint, and a moving tree each yield rc 2.  _Covers: FR-001, FR-003, FR-005, FR-012._
- [x] T018 [TDD] [US1] (same file as T017, so serial) Recall engine inside the runner: recall = planted-found / planted from each
  class's corpus; `recall=UNKNOWN` printed next to every "no findings" for a class without a corpus.  _Covers: FR-004, SC-002._
- [x] T019 [P] [SUBAGENT] [TDD] [US1] Class `stale-figures`: extends `scripts/verify-claim-ledger.sh`
  toward `--completeness` (recorded counts in carriers, CONTINUATION.md, docs) with a planted-stale corpus.  _Covers: FR-001._
- [x] T020 [P] [SUBAGENT] [TDD] [US1] Class `vacuous-gates`: gates that pass on an empty population or run
  zero cases; corpus of empty-population fixtures.  _Covers: FR-001._
- [x] T021 [P] [SUBAGENT] [TDD] [US1] Class `unproven-checks`: any check without a paired
  `--prove-failure`; built on `check-registry.tsv`.  _Covers: FR-001, FR-013, SC-007._
- [x] T022 [P] [SUBAGENT] [TDD] [US1] Class `pointer-drift`: gitlink vs `helix-deps.yaml` vs remote for
  ALL configured remotes (not only `origin`), and vs carriers.  _Covers: FR-001._
- [x] T023 [P] [SUBAGENT] [TDD] [US1] Class `content-boundary-rows`: registers the RED rows of
  `scripts/verify-content-boundary.sh` as items by count and path class; NEVER allow-lists them.  _Covers: FR-001._
- [x] T024 [P] [SUBAGENT] [TDD] [US1] Class `live-vs-source`: running binary/stamp vs `HEAD` for workshop
  (`/api/health` build id) and ai_interviewing; population_kind `wire`.  _Covers: FR-001, FR-017._
- [x] T025 [P] [SUBAGENT] [TDD] [US1] Class `build-if-missing`: start scripts that build only a missing
  binary (ai_interviewing `platform/scripts/start.sh:17` is the known seed).  _Covers: FR-001._
- [x] T026 [P] [SUBAGENT] [TDD] [US1] Class `missing-toolchain`: gates that exit 2 for an absent tool
  (tesseract, webkit libraries, bundle, jekyll, docker) → `Operator-blocked` items with the exact install command.  _Covers: FR-001._
- [x] T027 [P] [SUBAGENT] [TDD] [US1] Class `unregistered-scripts`: R5 as a sweep class across all owned scanroots.  _Covers: FR-001._
- [x] T028 [P] [SUBAGENT] [TDD] [US1] Class `unsealed-evidence`: gates that produce no sealed record.  _Covers: FR-001._
- [x] T029 [P] [SUBAGENT] [TDD] [US1] Class `untracked-blind-window`: gates over "the repo" that ignore
  untracked-not-ignored files without stating it.  _Covers: FR-001._
- [x] T030 [P] [SUBAGENT] [TDD] [US1] Class `private-in-public`: FR-020 scan reused as a sweep class
  (credentials, guessing language, private text) over public records.  _Covers: FR-001, FR-020._
- [x] T085 [P] [SUBAGENT] [TDD] [US1] Extend class `private-in-public` (T030) population to the numbered
  spec directories `specs/002-*/` through `specs/009-*/` (previously out of scope), and add a
  masked-output rule: the class MUST NEVER print a matched credential value — in its findings, its
  `--json` output, or any register item description — only a location, the class name, and a redaction
  marker (e.g. `[REDACTED len=N]`). RED: an unmasked run against a credential-shaped corpus row fails;
  GREEN: the same row's finding carries no recoverable secret text. Corpus follows the placeholder-token
  convention already ruled for T030 (no secret-shaped strings at rest).  _Covers: FR-020._
- [x] T086 [US2] Operator queue item (feeds the `security` wave T043 and the T050 queue): rotate the two
  account passwords T085's extended scan found exposed in the public `specs/007-*/` tree. Once a
  credential reaches public history, rotation is the only remedy (§11.4.10); name the affected accounts by
  reference only — never the credential value — with an exact rotation command and a recheck date.  _Covers: FR-009, FR-020._
- [x] T031 [P] [SUBAGENT] [TDD] [US1] Class `doc-count-drift`: documented counts vs measured counts
  (e.g. workshop `CLAUDE.md` gate counts).  _Covers: FR-001._
- [x] T032 [P] [SUBAGENT] [TDD] [US1] Class `coverage-gaps`: registers every `gap` cell from the
  coverage map (needs T052's coverage data; until then the baseline T036 records this class as `COULD-NOT-INSPECT`, never clean). Re-swept by **T087** once T052 exists; new findings from that
  re-sweep are cycle-2 items (the register freezes at T038).  _Covers: FR-001._
- [x] T033 [P] [SUBAGENT] [TDD] [US1] Class `guard-gaps`: destructive commands the PreToolUse guard does
  not block (`git checkout --`, `restore`, `stash`, `clean -fd`, `add -A`) — third-party/constitution code,
  so registered `classified: third-party` with the reporting route (FR-021).  _Covers: FR-001, FR-021._
- [x] T034 [P] [SUBAGENT] [TDD] [US1] Class `known-open-decisions`: the operator-decision backlog
  (behind-remote submodules, indexed evaluation artefacts, question-shape leak, oomd, Lumen leg,
  `GIT_OPTIONAL_LOCKS`, provider-CI unverified rows) as items with options and cost (FR-009).  _Covers: FR-001, FR-009._
- [x] T035 [TDD] [US1] Determinism harness `scripts/zero-gap-determinism.sh` (`--check <id>`; N=5
  repeats; sha256 of normalised output; any difference ⇒ registered UNSTABLE, not evidence).  _Covers: FR-003, FR-015, SC-001, SC-006._
- [x] T036 [US1] BASELINE sweep on a quiet tree (on a frozen REAL COPY — `rsync -a` of the tracked tree plus needed untracked inputs, never hardlinks — if the live tree moves) and the
  per-class recall table. Nothing is seeded yet.  _Covers: FR-001._
- [ ] T037 [P] [TDD] [US1] CREATE `workable-items-vsc report --by-module` (does not exist yet) generating a per-module page (SC-010) — RED: golden-bad register yields rc 1;
  timed walk-through recorded once.  _Covers: FR-024, SC-010._
  STATUS 2026-09-26: code + tests delivered and reviewed (rc 0/1/2 proven, script timing 35 ms); the SC-010 HUMAN timed walk-through is PENDING and is taken at the T038 checkpoint — this task is ticked only when that walk-through is recorded.
  S5 2026-10-21: machine half automated -- `scripts/zero-gap-module-page-check.sh` (registered, 8-case paired proof): page for the live register generated in ~0.1 s, 23 roster modules all present. NOT ticked: the SC-010 HUMAN two-minute read is an operator act.
- [x] T081 [TDD] [US1] (after T037; numbered out of sequence to keep earlier ids stable) Improvement intake:
  CREATE sweep class `improvement-candidates` (`scripts/zero-gap-class-improvement-candidates.sh`, corpus
  `_tests/fixtures/zero-gap/improvement-candidates/`) that harvests improvement candidates from recorded
  operator decisions, KNOWN-LIMITATIONS-style documents and `Operator-blocked` items, PLUS a manual intake
  path (`gap add --kind improvement --measurable-target ...`). RED: a candidate with no measurable target is
  rejected (V-G4). Operator decision 2026-09-26: cycle-1 improvement scope is **all 10** proposed
  improvement items (no cap); T038 records this at the checkpoint and **T090** closes them.  _Covers: FR-001, FR-025._
- [x] T084 [US1] (after T081; BEFORE T038 — operator decision 2026-09-26 pulls this forward from T047 to
  resolve the T038 vs `contracts/register-cli.md:46-50` deadlock: `gap add` refuses an unmigrated DB, but
  migrating flips `verify-workable-items.sh` G5 rc 2 to rc 1 until the roster gap is filled) EARLY
  live-register migration + roster ratification: run `gap migrate` (T006) against the LIVE
  `docs/workable_items.db`, not a copy; add the operator-ratified 8 roster rows -- `challenges,
  doc_processor, llm_orchestrator, llm_provider, llms_verifier, qa, security, vision_engine` -- to
  `docs/workable-items/sub-projects.tsv`, then run `roster` and `seed-roster`; record that
  `submodules/llm_provider` (HelixDevelopment) duplicates `submodules/LLMProvider` (vasic-digital) and is
  registered as its own item. Capture G5's rc before and after. This satisfies T047's roster-row/migration
  steps; T047 continues with the rest of its governance-drift/docs-drift closure only.  _Covers: FR-002, FR-006._
- [x] T038 [REVIEW] [US1] (after **T084**'s early migration + roster ratification) Independent review of
  the runner, each class's recall claim and the baseline output. ONLY THEN: seed the now-migrated LIVE
  register with `gap add`, publish the recall table, and take the **human checkpoint** -- operator decision
  2026-09-26: cycle-1 improvement scope is all 10 proposed improvement items -- and run `gap freeze --cycle 1`
  immediately (FR-026) -- discoveries made during the closure waves are assigned to cycle 2.  _Covers: FR-025, FR-026, SC-011._

**Checkpoint**: the register is complete relative to its stated recall and byte-stable; MVP delivered.

---

## Phase 4: User Story 2 — every item closed with proof or classified (P1)

### Closure-wave protocol (applies to EVERY wave task T043–T049)

Each wave task MUST follow this, verbatim, or stop and queue:
(a) **Selection by query**: items = `workable-items-vsc gap summary --json` filtered by the wave's
    category and `cycle=1`; the list is captured at start and does not grow mid-wave.
(b) **Per-item loop** (named, no shortcuts): read `docs/zero-gap/CLOSURE.md` → capture RED →
    fix → `scripts/zero-gap-verify.sh --item <id>` → `item_verdicts` row from a DIFFERENT agent →
    independent review → `gap close`.
(c) **Done condition**: zero `open` items remain in the category AND every `classified` item passes V-G2.
(d) **Batch limit**: at most 5 items per subagent dispatch, one heavy job at a time, `MemoryMax=16G`.
(e) **Stop-and-queue**: anything operator-owned (gitlink bumps, installs, site pushes, provider or
    `.claude/settings.json` changes, deploys) is queued as `Operator-blocked` with the exact command.
(f) **Bans**: never touch the live workshop binary (`workshop/platform/bin`), never copy private text, never edit
    a third-party gitlink, never stage with `add -A`.
(g) **Ownership**: an item spanning categories belongs to its PRIMARY category's wave; one committer per repository.

**Goal**: each item ends closed-with-evidence, classified (four reasons), or open with a dated plan.
**Independent Test**: pick a closed item; its check fails on the pre-fix ref and passes on the current ref.

- [x] T039 [TDD] [US2] `scripts/zero-gap-verify.sh --item <id>`: re-runs the recorded check against the
  pre-fix ref (scratch worktree) and the current ref; both captured as sealed records; a hollow check
  (passes on both) refuses closure.  _Covers: FR-007, SC-004._
- [x] T040 [TDD] [US2] `scripts/zero-gap-guard-checks.sh` (FR-023): a diff that removes a
  `check-registry.tsv` row, deletes a check, or adds an allow-list/exempt entry without a paired proof
  fails; wired into `scripts/pre-push-gates.sh`. Files: `scripts/zero-gap-guard-checks.sh`, `scripts/pre-push-gates.sh`.  _Covers: FR-013, FR-023, SC-007._
- [x] T041 [TDD] [US2] (after T040; serial on `scripts/pre-push-gates.sh`) Third-party edit guard as a
  pre-push gate check: refuse a push whose diff modifies files under `submodules/superspec` or any
  gitlink classified third-party; classification data in `docs/zero-gap/`.  _Covers: FR-021._
- [x] T042 [US2] Closure procedure document `docs/zero-gap/CLOSURE.md` (hand-written rules only — including the severity/category rubric from data-model.md; every
  status and count is generated): RED-first, evidence capture, independent verdict, review, `research_ref`.
- [ ] T043 [P] [SUBAGENT] [REVIEW] [US2] CLOSURE WAVE `security` — every item of category `security`
  (credential handling and any destructive-command guard gap that IS fixable project-side; editing
  `.claude/settings.json` is queued as an operator decision, not done) via the protocol above.
  NOT CLOSED (S5, 2026-10-21): a register closure needs the register's own RED/GREEN, a different verifier and a register commit; the open items of this wave are listed in `docs/zero-gap/n7s5/register-open-items.md` and the classified ones in `operator-queue-register-S5.md`. Fix work for VSC-379 is delivered (T065 + seal-checks); its closure packet needs an independent verifier.
- [ ] T044 [P] [SUBAGENT] [REVIEW] [US2] CLOSURE WAVE `data-integrity` and `content-boundary`.
  NOT CLOSED (S5, 2026-10-21): a register closure needs the register's own RED/GREEN, a different verifier and a register commit; the open items of this wave are listed in `docs/zero-gap/n7s5/register-open-items.md` and the classified ones in `operator-queue-register-S5.md`. Fix work for VSC-379 is delivered (T065 + seal-checks); its closure packet needs an independent verifier.
- [ ] T045 [P] [SUBAGENT] [REVIEW] [US2] CLOSURE WAVE `false-evidence` (vacuous gates, unproven checks,
  hollow proofs, stale figures).
  NOT CLOSED (S5, 2026-10-21): a register closure needs the register's own RED/GREEN, a different verifier and a register commit; the open items of this wave are listed in `docs/zero-gap/n7s5/register-open-items.md` and the classified ones in `operator-queue-register-S5.md`. Fix work for VSC-379 is delivered (T065 + seal-checks); its closure packet needs an independent verifier.
- [ ] T046 [P] [SUBAGENT] [REVIEW] [US2] CLOSURE WAVE `availability` and `build-freshness`
  (ai_interviewing start-script trap; live-vs-source drift).
  NOT CLOSED (S5, 2026-10-21): a register closure needs the register's own RED/GREEN, a different verifier and a register commit; the open items of this wave are listed in `docs/zero-gap/n7s5/register-open-items.md` and the classified ones in `operator-queue-register-S5.md`. Fix work for VSC-379 is delivered (T065 + seal-checks); its closure packet needs an independent verifier.
- [ ] T047 [P] [SUBAGENT] [REVIEW] [US2] CLOSURE WAVE `governance-drift` and `docs-drift`
  (carrier/CONTINUATION/README counts, workshop CLAUDE.md counts, badge row §11.4.259, zero-findings
  sweep §11.4.261 items actionable in this tree). The roster rows and live-register migration for the G4
  gap were pulled forward to **T084** (run BEFORE T038 seeding, operator decision 2026-09-26); this wave
  closes the remaining roster classification only: per that same operator decision, `doc_processor`,
  `llm_orchestrator`, `llm_provider`, `vision_engine` and `qa` are **OWNED** modules -- their findings stay
  `open` here, are fixed inside each module's own repository, and each is closed by ONE gitlink bump per
  module (T050, each bump its own operator decision); `challenges`, `llms_verifier` and `security` close
  in-tree by this wave. `submodules/llm_provider` (HelixDevelopment) duplicates `submodules/LLMProvider`
  (vasic-digital) and is registered as its own item. See also **T091** (CONTINUATION.md §3 point-in-time
  rule).
  NOT CLOSED (S5, 2026-10-21): a register closure needs the register's own RED/GREEN, a different verifier and a register commit; the open items of this wave are listed in `docs/zero-gap/n7s5/register-open-items.md` and the classified ones in `operator-queue-register-S5.md`. Fix work for VSC-379 is delivered (T065 + seal-checks); its closure packet needs an independent verifier.
- [x] T091 [TDD] [US2] Add a "CONTINUATION.md §3 point-in-time rule" row to
  `docs/zero-gap/point-in-time.tsv` (the doc-count-drift/stale-figures exemption list): CONTINUATION.md §3
  ("active work") entries are point-in-time status notes, true when written, and MUST NOT be re-flagged as
  stale-figures or doc-count-drift findings on every later re-measure -- only an entry carrying its own
  dated caption is exempt; an entry without one remains a finding. RED: an existing captioned §3 line still
  registers as a finding before the rule is wired in; GREEN: the same captioned line is excluded while an
  uncaptioned line in the same section remains a finding. Wire the rule into the `stale-figures` (T019) and
  `docs-drift`/`governance-drift` (T047) classes.  _Covers: FR-020, FR-024._
- [ ] T048 [P] [SUBAGENT] [REVIEW] [US2] CLOSURE WAVE `ux-accessibility` (workshop, ai_interviewing, sites).
  NOT CLOSED (S5, 2026-10-21): a register closure needs the register's own RED/GREEN, a different verifier and a register commit; the open items of this wave are listed in `docs/zero-gap/n7s5/register-open-items.md` and the classified ones in `operator-queue-register-S5.md`. Fix work for VSC-379 is delivered (T065 + seal-checks); its closure packet needs an independent verifier.
- [ ] T049 [P] [SUBAGENT] [REVIEW] [US2] CLOSURE WAVE `host-capability` -- prepare and queue the
  `Operator-blocked` install items (tesseract, webkit libs); verify everything else.
  NOT CLOSED (S5, 2026-10-21): a register closure needs the register's own RED/GREEN, a different verifier and a register commit; the open items of this wave are listed in `docs/zero-gap/n7s5/register-open-items.md` and the classified ones in `operator-queue-register-S5.md`. Fix work for VSC-379 is delivered (T065 + seal-checks); its closure packet needs an independent verifier.
- [ ] T088 [P] [SUBAGENT] [REVIEW] [US2] CLOSURE WAVE `test-coverage` (data-model.md:45-46) -- every item
  of that category via the wave protocol above.  _Covers: FR-006, FR-007._
  NOT CLOSED (S5, 2026-10-21): a register closure needs the register's own RED/GREEN, a different verifier and a register commit; the open items of this wave are listed in `docs/zero-gap/n7s5/register-open-items.md` and the classified ones in `operator-queue-register-S5.md`. Fix work for VSC-379 is delivered (T065 + seal-checks); its closure packet needs an independent verifier.
- [ ] T089 [P] [SUBAGENT] [REVIEW] [US2] CLOSURE WAVE `other` (data-model.md:45-46) -- every item of that
  category via the wave protocol above.  _Covers: FR-006, FR-007._
  NOT CLOSED (S5, 2026-10-21): a register closure needs the register's own RED/GREEN, a different verifier and a register commit; the open items of this wave are listed in `docs/zero-gap/n7s5/register-open-items.md` and the classified ones in `operator-queue-register-S5.md`. Fix work for VSC-379 is delivered (T065 + seal-checks); its closure packet needs an independent verifier.
- [ ] T090 [P] [SUBAGENT] [REVIEW] [US2] CLOSURE WAVE `kind=improvement` -- cycle-1 scope is ALL 10
  proposed improvement items (operator decision 2026-09-26, T081/T038); each closes only once its stated
  `measurable_target` (FR-025) is met and independently verified, regardless of which category it primarily
  belongs to.  _Covers: FR-025, FR-006._
  NOT CLOSED (S5, 2026-10-21): a register closure needs the register's own RED/GREEN, a different verifier and a register commit; the open items of this wave are listed in `docs/zero-gap/n7s5/register-open-items.md` and the classified ones in `operator-queue-register-S5.md`. Fix work for VSC-379 is delivered (T065 + seal-checks); its closure packet needs an independent verifier.
- [ ] T050 [US2] Operator queue: every `Operator-blocked` and `classified` item lists its unblock options,
  cost, exact command, owner and recheck date (FR-009); present the queue to the operator. Includes the
  gitlink bumps that end each wave -- one bump per **OWNED** module from T047 (`doc_processor`,
  `llm_orchestrator`, `llm_provider`, `vision_engine`, `qa`) and the three behind-remote submodules -- plus
  **T086**'s credential-rotation item.  _Covers: FR-006, FR-009, SC-003._
  S5 2026-10-21: `docs/zero-gap/operator-queue-register-S5.md` lists all 50 classified items with owner, recheck date, elapsed flag and grouped unblock options/costs (labelled estimates; the register itself stores none -- 0 of 50 bodies carry `cost:`). 25 of them (+18 open items' plan_due) are elapsed at 2026-10-21 -> V-G2/V-G10 findings (35 total). NOT ticked: the options still need the operator's confirmation and a register write.
- [ ] T051 [REVIEW] [US2] Independent review of all closed items' evidence pairs: for each item closed in
  Phase 4, confirm the recorded pre-fix (RED) and post-fix (GREEN) records are genuine, correctly paired
  and reviewed by an actor different from the fixer -- a ONE-TIME audit of the CAPTURED records, not a
  re-execution of the underlying checks (T073 re-runs those).  _Covers: FR-022._

  PENDING-INDEPENDENT-REVIEW: not performed by the producer; see `docs/zero-gap/n7s5/review-packets.md`.
**Checkpoint**: zero items lack a state, owner or evidence (SC-003); no item is classified except for the four reasons.

---

## Phase 5: User Story 3 — every test kind applied to every part (P2)

**Goal**: a generated module × test-kind matrix with zero blank or unexplained cells.
**Independent Test**: delete one kind's checks in a disposable copy — the cell becomes a gap.

- [x] T052 [TDD] [US3] Generator `scripts/zero-gap-coverage.sh` + data `docs/zero-gap/coverage.tsv`
  (`subject`, `test_kind`, `status ∈ {check,check-red,designed-red,n/a,gap,could-not-run}`, `ref`); a `check` cell whose last
  recorded run executed zero cases becomes a gap; missing tool ⇒ `could-not-run:<tool>`; `--prove-failure`.  _Covers: FR-010, FR-011, SC-005._
- [ ] T087 [US3] (after T052) Coverage re-sweep: re-run sweep class `coverage-gaps` (T032) against T052's
  real coverage data, replacing its `COULD-NOT-INSPECT` baseline reading. Any new `gap` item this re-sweep
  finds is assigned to **cycle 2** (the register was frozen at cycle 1 in T038); it does not reopen a
  frozen item.  _Covers: FR-010, FR-026._
  DONE-AS-RERUN 2026-10-21 (S5): `T087-coverage-gaps-class-run.txt` -- class run over the tracked map: 199 findings, 12 could-not-inspect, rc 1 (192 gap cells + check-red). Nothing was closed; the cells are cycle-2 intake (`cycle-2-candidates.tsv`). NOT ticked: SC-005 is not met.
- [ ] T053 [SUBAGENT] [US3] Re-measure every cell of the seed matrix from research D10 with real runs
  (not name counts) and write the true map; extra kinds proposed: content-boundary, claim-ledger, gate
  paired-mutation, SEO/i18n completeness, link integrity, export validation, provider-CI,
  host-capability, fuzz, visual-diff.  _Covers: FR-010._
  S5 2026-10-21: the real-run measurer already exists (`zero-gap-coverage-measure.py`). Root re-measured in this worktree: `docs/zero-gap/n7s5/T053-root-remeasure.txt` -- 7 root cells degrade to could-not-run because the submodules are not checked out here (integration, contract, content-boundary, fuzz shows check-red from the missing continuum replace dir = environment, not a regression); the other cells equal the tracked map. Submodule subjects cannot be re-measured here. NOT ticked.
- [ ] T054 [P] [SUBAGENT] [TDD] [US3] Close gap cells: contract tests for workshop and ai_interviewing HTTP APIs.
  BLOCKED (S5): workshop and ai_interviewing are submodules not checked out in this worktree and gitlinks must not be modified; contract tests belong in those repositories.
- [ ] T055 [P] [SUBAGENT] [TDD] [US3] Close gap cells: load/perf for workshop and ai_interviewing
  (bounded, `MemoryMax`, against a scratch server — never the live one).
  BLOCKED (S5): same reason as T054; load/perf must target a scratch server of the module, which needs the module built.
- [ ] T056 [P] [SUBAGENT] [TDD] [US3] Close gap cells: stress/chaos for workshop backend, ai_interviewing,
  verdict, passage, curriculum-kit (kill/restart, provider-down, slow-backend, and disk-full simulated ONLY on a bounded tmpfs or inside a container — never the host filesystem).
  BLOCKED (S5): same reason as T054 (workshop, ai_interviewing, verdict, passage, curriculum-kit are submodules).
- [ ] T057 [P] [SUBAGENT] [TDD] [US3] Close gap cells: fuzz targets (`func Fuzz`) for parsers/validators
  outside `submodules/qa`.
  PARTIAL (S5): umbrella parsers already carry 12 fuzz targets; +`FuzzLoadChainBinder` and `FuzzValidateWireCapture` (20 s each, no finding, `T057-fuzz-*.txt`). Submodule parsers are out of reach here. NOT ticked.
- [ ] T058 [P] [SUBAGENT] [TDD] [US3] Close gap cells: mutation proofs for modules without any
  (ai_interviewing, verdict, passage, umbrella `_tools/gen`), run on COPIES.
  BLOCKED (S5) for ai_interviewing/verdict/passage (submodules); umbrella `_tools/gen` is already covered by `scripts/prove-umbrella-mutants.sh` (registered, `umbrella-mutation` cell: check, 5 cases).
- [ ] T059 [P] [SUBAGENT] [TDD] [US3] Close gap cells: accessibility for ai_interviewing frontend;
  security spec for workshop frontend.
  BLOCKED (S5): frontends live in submodules.
- [ ] T060 [P] [SUBAGENT] [TDD] [US3] Close gap cells: determinism tests per module beyond
  `reproducibility-selftest.sh`; manual-QA-readiness checks (`scripts/qa-up.sh` boots, all four health
  endpoints answer, documented ports discovered not fixed).
  PARTIAL (S5): `zero-gap-determinism-registry.sh` adds a per-check determinism census; per-module determinism and `qa-up.sh` readiness need the modules (submodules) -- BLOCKED here.
- [ ] T061 [REVIEW] [US3] Independent review of the matrix and of any test that reports PASS with zero cases.

  PENDING-INDEPENDENT-REVIEW: packets in `docs/zero-gap/n7s5/review-packets.md`; no second actor has reviewed.
**Checkpoint**: SC-005 — no blank cell; every gap is a register item.

---

## Phase 6: User Story 4 — evidence that cannot lie (P1)

**Goal**: every claim backed by sealed, reproducible, machine-created evidence; no false result anywhere.
**Independent Test**: re-run any recorded command five times on an unchanged state → five identical verdicts; break the guarded thing → the verdict flips.

- [ ] T062 [TDD] [US4] `scripts/zero-gap-scan-records.sh` (FR-020): guessing language in causal
  statements, credentials, private-text leakage over `docs/zero-gap/`, `specs/010-*/`, the register export
  and evidence streams; release gate wired into `gap freeze` and the pre-push gates (after T041, before
  T065; part of the push-path order T040 -> T041 -> T062 -> T065); corpus of planted violations.  _Covers: FR-020, SC-008._
  DONE 2026-10-21 (n7-S5): `scripts/zero-gap-scan-records.sh` (3 layers guessing/credential/private; registered, `--prove-failure` 15 cases incl. planted corpus), pre-push gate Z2, `gap freeze` release gate (Go tests `gap_scanrecords_test.go`). Evidence: `docs/zero-gap/n7s5/T062-*.txt`. Also fixed a T063 regression found on the way (schema `allOf` made every sealing refuse; see `T063fix-*.txt`). Independent review PENDING (producer is not the verifier).
  PORT NOTE 2026-12-25: unticked on main. The scanner and the `gap freeze` gate are ported; the pre-push gate Z2 is not (`scripts/pre-push-gates.sh` had diverged, main was kept).
- [ ] T063 [TDD] [US4] Wire-evidence rule (FR-017): records with `population_kind=wire` MUST carry a
  wire-capture digest (HTTP response or socket capture); source-only measurements are labelled `source`. RED: a `wire` record without a capture digest is rejected.  _Covers: FR-014, FR-017._
  DONE 2026-10-21 (n7 branch n7-010-complete): `wire_capture_digest` + `wire_capture_kind{http_response,socket}` added to `EvidenceRecord`/`evidence-record.schema.json`; wire requires both, non-wire forbids both, all-zero digest refused. RED `docs/zero-gap/n7/T063-RED.txt` (2 FAIL on the unmodified validator), mutant (check disabled) caught by 3 tests `docs/zero-gap/n7/T063-MUTANT.txt`, GREEN `go test ./internal/wi` for the new tests. Independent review pending (producer is not the verifier).
  PORT NOTE 2026-12-25: unticked on main. The evidence file named `T063-GREEN.txt` was a FAILING whole-package log (its one failure is the roster test, not a T063 test, and that test is corrected here); it is now named `docs/zero-gap/n7/T063-fullpkg-FAIL-2026-10-21.txt`. A later whole-package pass is `n7s5/T068-GREEN-fullpkg.txt`, taken on the lost branch. Tick after a recorded `go test ./...` pass on main and the independent review.
- [ ] T064 [US4] Run the five-repeat determinism harness over every registered check; register each
  UNSTABLE check as an item and exclude it from evidence until fixed.  _Covers: FR-015, SC-006._
  PARTIAL 2026-10-21 (n7-S5): `scripts/zero-gap-determinism-registry.sh` (5-repeat census over every registered check on a frozen real copy; UNSTABLE -> `docs/zero-gap/unstable-checks.tsv`; denylisted/slow checks are listed NOT-RUN with a reason, rc 2). Registered, `--prove-failure` 6 cases. The census result is in the S5 report. NOT ticked until the census is complete (see report).
- [ ] T065 [TDD] [REVIEW] [US4] (after T041; the LAST task touching the push path) Feed sealed records from `run_gate` in `scripts/pre-push-gates.sh`
  (timestamp, fingerprints, seal) — careful: the gate runner is the push path; RED first, then a
  dry-run push; revert plan documented. Files: `scripts/pre-push-gates.sh`.
  DONE 2026-10-21 (n7-S5): `run_gate` executes each gate through the sealing adapter (`gate_exec`/`seal_exec`; PREPUSH_SEAL=auto|1|0, revert plan in the script header). RED `docs/zero-gap/n7s5/T065-RED.txt` (6 of the new proof cases failed on the unmodified runner), GREEN `T065-GREEN.txt`; dry run of the real runner with the REAL adapter and a verifying chain afterwards: `T065-dryrun-real-adapter.txt` (scratch repo; no push was made). Independent review PENDING.
  PORT NOTE 2026-12-25: unticked on main. The `run_gate` sealing described here is NOT in main's `scripts/pre-push-gates.sh`; it exists only in commit `a7408c52`. The adapter-side parts and `scripts/zero-gap-seal-checks.sh` are ported.
- [ ] T066 [SUBAGENT] [TDD] [US4] (after T019; same ledger) Widen `docs/claim-ledger.tsv` toward `--completeness`: register the
  carriers' and CONTINUATION.md's recorded counts as ledger rows with their re-measure commands.
  PARTIAL 2026-10-21 (n7-S5): +2 ledger rows (`carriers-gitmodules-url-count`, `continuation-gitlink-count`; CONTINUATION.md added as a surface). RED `T066-RED.txt` (the stale `# 13 URLs` claim measured FALSE against 22; the CONTINUATION row ORPHAN on the old text), GREEN `T066-GREEN.txt`. Both stale claims were corrected in the same change (carriers in lockstep). NOT ticked: `--completeness` still reports 344 figures, 12 badges with 12 registered rows.
  PORT NOTE 2026-12-25: the two ledger rows and the text corrections were NOT ported: they assert 22 submodules, which main has since passed.
- [ ] T067 [US4] Verify SC-006/SC-007/SC-008 across the whole tree and record the tables.  _Covers: SC-007, SC-008._

**Checkpoint**: zero unmeasured assertions, zero unsealed evidence, every check proven able to fail.

---

## Phase 7: User Story 5 — independent verification and no silent regression (P2)

**Goal**: a different automated agent verifies every closed item; the system re-measures daily.
**Independent Test**: revert a closed item's fix in a disposable copy — the next run flags reopen-pending with failing evidence.

- [x] T082 [TDD] [SUBAGENT] [US5] Fix T014 finding N3 in the witness-fetch guard (before T069 runs the
  witness fetch daily): add `--no-recurse-submodules --no-auto-maintenance --upload-pack=git-upload-pack
  -c core.fsmonitor=false` to the fetch invocation (and to the separate `git ls-files` call that locates
  the tracked anchor), and correct the header text and `history.go:384` comment that wrongly claim the
  fetch runs on the remote's side / never executes anything on this host. CORRECTED 2026-09-26: `-c
  remote.<r>.uploadpack=...` does NOT override a hostile config (git errors "more than one uploadpack
  given" and still runs the configured program) — `--upload-pack=git-upload-pack` is the flag that
  actually wins; measured, not guessed. `core.sshCommand` and `credential.helper` are DELIBERATELY LEFT
  OPEN and test-pinned (closing either breaks real operator ssh/credential setup for the three umbrella
  remotes). RED: an unfixed fetch against a crafted origin with a populated submodule and a
  `remote.<r>.uploadpack` override executes the marker; GREEN: the same origin no longer executes it and
  the corrected comment matches the verified behaviour. STATUS 2026-09-26: implemented (84/0 proof, 6 new
  Go tests, 5 mutations caught) — independent review pending; ticked only after review passes.  _Covers: FR-018._
- [ ] T083 [P] [US5] Bootstrap the first TRACKED `docs/zero-gap/anchor.json` (the STORE LOCATION ruling in
  progress.yml requires it tracked, no paths inside): prepare the exact `continuum-integrity anchor write`
  invocation and the expected `{head_digest, entry_count, anchor_strength: "policy"}` shape, and confirm
  `scripts/zero-gap-evidence-chain.sh --verify` reads it. The first commit is `Operator-blocked` (FR-009,
  exact command queued) -- until it lands, `--verify` MUST report rc 2, never rc 0. Gates T068's
  `--verify rc 0` requirement and T074's cycle-1 anchor export.  _Covers: FR-009, FR-016._
  PREPARED 2026-10-21 (n7-S5): command, expected shape and rollback in `docs/zero-gap/operator-queue-S5.md` (OQ-S5-ANCHOR); flow demonstrated on a throwaway repo (`T083-scratch-demo.txt`: --verify rc 2 before commit, rc 0 after). `--verify` in the worktree reads rc 2. NOT ticked: the first commit is Operator-blocked.
- [x] T068 [TDD] [US5] (after T082, T083) Independent-verdict flow: `item_verdicts` rows require `actor ≠ fixer`
  (`actor_kind` agent|script); RED: a verdict whose actor equals the fixer is rejected; disagreement blocks `gap close`; uses the constitution
  `independence_tier.sh` where applicable.  _Covers: FR-018._
  **T082 fixes T014 finding N3 before T069 runs the witness fetch daily** (no submodule recursion, no
  auto-maintenance, pin `remote.<r>.uploadpack`; see progress.yml). T068 also depends on **T083**'s tracked
  anchor existing, so `scripts/zero-gap-evidence-chain.sh --verify` can return rc 0 rather than rc 2.
  **T068 MUST ALSO bind closure evidence to the evidence chain** (T009 re-review rulings, 2026-09-25): `gap close` and `gap verdict`
  require, for every cited RED/GREEN/verifier record, that `sha256(record bytes)` equals the `artifact_path` of the chain record whose
  `seq = chain_seq` in a store that `scripts/zero-gap-evidence-chain.sh --verify` passes (rc 0); the verifier record's
  `author_session_id` must differ from the GREEN's; a closed item is re-verified against the chain on every `validate`. Until T068
  lands, **"closed" means structurally consistent and self-asserted, NOT proof of an independent run** (an unsigned verifier record can be
  forged by editing a copy of the GREEN — demonstrated in review); the operator inherits that residual risk and FR-016/FR-018 are NOT
  claimed met by the register alone. (FR-016, FR-018)
  DONE 2026-10-21 (n7-S5): V-G13 (`internal/wi/chainbind.go`) binds every cited RED/GREEN/verifier record to the chain (sha256 of the record bytes == chain `artifact_path` at `chain_seq`, store passes `zero-gap-evidence-chain.sh --verify`, verifier session != GREEN session); `gap close`/`gap verdict` require it unless `--skip-chain-binding REASON` (printed); `validate --chain-store DIR` re-verifies closed items. RED `T068-RED.txt`, GREEN `T068-GREEN-fullpkg.txt` (whole package). Retroactive real-register measurement (read-only): 88 of 88 cited records of the 25 closed gap items bind, no shared session (`T068-real-register-binding-measurement.txt`). Until OQ-S5-ANCHOR lands `--verify` is rc 2, so the default (no skip flag) close/verdict stay blocked -- by design. `validate` binding is opt-in (`--chain-store`); making it the default is an operator decision (it would block `validate` wherever the untracked store is absent). Independent review PENDING.
- [ ] T069 [TDD] [US5] (after T082's N3 fix) `scripts/zero-gap-daily.sh` per `contracts/daily-job.md`: `flock` single-instance,
  long-op registered BEFORE it runs in `.remember/logs/zero-gap/ops-registry.jsonl` with the exact
  §11.4.232(A) terminal states, heartbeat and no-progress budget, host-pressure refusal (rc 2),
  fingerprint before/after, sealed records, untracked report, `notify-send` on RED/STALE, reopen requests
  appended to `.remember/logs/zero-gap/reopen-queue.jsonl` — and NEVER any write to tracked files. It runs on a frozen REAL COPY (`rsync -a`, never `cp -al`/hardlinks: gates rewrite tracked evidence files in place — the pre-push run regenerated tracked PNGs and `perf-budget.json` on 2026-09-25 — and a hardlink snapshot would write through into the live tree; the live tree also moves constantly). RED: `git status --porcelain`, recursing into submodules, is byte-identical before and after a run that includes `--run-proofs`. `--now` for on-demand.  _Covers: FR-019._
  DONE 2026-10-21 (n7-S5): `scripts/zero-gap-daily.sh` (flock, registry-before-run, pressure refusal rc 2, frozen rsync copy, sealed steps via adapter, reopen queue in the exact `gap apply-queue` shape, UNSTABLE handling, no-progress reaper). Registered; `--prove-failure` 16 cases; hardlink mutant caught (`T069-MUTANT-hardlink.txt`). Honest limit: umbrella scope only (gitlinks not copied); the full real-tree run needs the main checkout (constitution recorder) -- worktree run is rc 2 by design (`T069-real-worktree-run.json`). Independent review PENDING.
  PORT NOTE 2026-12-25: unticked on main. The RED this task asks for (`git status` byte-identical across a run that includes `--run-proofs`) was never shown: the only real-tree record is `--cheap` with rc 2 steps. A full run could not have succeeded, because the no-progress budget watched a log that stays silent while a step is sealed and reaped every step longer than 30 minutes. That is fixed here, with new proof cases (M5c, M5d, M5e, M9). The proof passed on 2026-12-26, and with the two fixes reverted exactly M5c and M9 fail; `T069-prove-failure.txt` is the older 16-case output. Tick after a recorded full run.
- [x] T070 [P] [US5] Prepare `ops/systemd/zero-gap-daily.service` and `zero-gap-daily.timer`
  (`OnCalendar=daily`, `Persistent=true`, `RandomizedDelaySec=900`, `MemoryMax=16G`, `Nice=10`,
  `IOSchedulingClass=idle`) and their install/uninstall notes — NOT installed.  _Covers: FR-019._
  DONE 2026-10-21 (n7-S5): `ops/systemd/zero-gap-daily.{service,timer}` + README (templates, NOT installed); `systemd-analyze --user verify` output in `docs/zero-gap/n7s5/T070-systemd-analyze.txt`.
- [ ] T071 [TDD] [REVIEW] [US5] Revert test (SC-009) in a disposable copy: revert a closed item's fix →
  daily run queues reopen-pending with the failing evidence; `gap apply-queue` inside a commit reopens it.  _Covers: FR-019, SC-009._
  DONE 2026-10-21 (n7-S5): `TestT071RevertedFixIsFlaggedQueuedAndReopened` (real daily script + real `gap apply-queue` in a disposable repo); mutant (queue shape broken) caught, `T071-MUTANT.txt`, GREEN `T071-GREEN.txt`. Independent review PENDING.
  PORT NOTE 2026-12-25: unticked on main. The task carries [REVIEW] and its review is pending; the daily script it exercises has changed since `T071-GREEN.txt`.
- [ ] T072 [US5] Queue the timer installation as an `Operator-blocked` item with the exact commands
  (`systemctl --user daemon-reload`, `enable --now`) and the rollback.
  PARTIAL 2026-10-21 (n7-S5): exact commands, rollback, cost, owner, recheck date queued in `docs/zero-gap/operator-queue-S5.md` (OQ-S5-TIMER). NOT ticked: the Operator-blocked REGISTER row was not written (tracked binary DB written concurrently by sibling streams).
- [ ] T073 [US5] Independent verification pass: after Phases 5-7 have run (the tree may have changed since
  Phase 4 closed each item), a different agent RE-RUNS the recorded CHECK COMMAND of EVERY closed item
  against the current tree and records its verdict -- unlike T051's one-time evidence-pairing audit, this
  re-executes; any disagreement reopens the item.  _Covers: FR-018, SC-004._

  PENDING-INDEPENDENT-REVIEW: needs a different actor re-running the recorded check of every closed item; `scripts/zero-gap-daily.sh` now runs those checks daily (closed-item re-checks) once the timer is installed (OQ-S5-TIMER).
**Checkpoint**: SC-004 and SC-009 hold; the daily job runs on demand and is ready for the operator to install.

---

## Phase 8: Polish, freeze and hand-off

- [ ] T074 Close cycle 1: verify the T038 freeze still re-derives byte-identically, write
  `docs/zero-gap/cycles/1/` (freeze.json, register export, chain head + anchor); items discovered during the waves are
  already in cycle 2.  _Covers: FR-026, SC-011._
  PARTIAL (S5): freeze re-derives byte-identically (`T074-freeze-rederive.txt`, sha256 808f2ad6...); `cycles/1/register-summary-2026-10-21.json` and `chain-head-2026-10-21.json` written. NOT ticked: the anchor (OQ-S5-ANCHOR) is Operator-blocked and `freeze.json` is immutable (chain_head stays null).
- [ ] T075 Update every carrier and document whose stated fact changed (same commit as its cause):
  CLAUDE.md/AGENTS.md/QWEN.md/GEMINI.md (lockstep), `CONTINUATION.md`, `docs/check-registry.md`,
  workshop `CLAUDE.md` counts; run `scripts/verify-claim-ledger.sh` and `scripts/continuation-check.sh`.
  PARTIAL (S5): CONTINUATION.md (gate Z2 row + S5 section), carriers' stale `# 13 URLs`, CONTINUATION gitlink count, claim-ledger rows. Remaining continuation-check DRIFT in a worktree is submodule-absence (C5) and pre-existing release commits (C3).
  PORT NOTE 2026-12-25: the CONTINUATION.md, carrier and claim-ledger edits were NOT ported (main is newer).
- [ ] T076 [P] Generate exports for new docs per §11.4.65 where a generator exists; record any gap as an item.
  GAP (S5): exports for the new docs need the docs-chain tooling of the constitution submodule (absent here); pandoc and weasyprint exist locally but the registered chain would flag unregistered exports. Recorded here as the gap item.
- [ ] T077 Run `quickstart.md` end to end (every [TARGET] command now exists) and paste the outputs.
  PARTIAL (S5): sections 0-5 run; three stale commands corrected in quickstart.md (coverage has no --json; --check takes a class id; scan-records is rc 2 without a private source). Outputs: `docs/zero-gap/n7s5/T077-*.txt`.
- [ ] T078 If the programme discovered new project-wide rules, propose an amendment to the PROJECT
  `.specify/memory/constitution.md` via `/speckit-constitution` (MINOR bump); `submodules/constitution` is never edited.
  NONE (S5): no new project-wide rule was discovered; the one design lesson (a contract edit must be loaded by the interpreter that enforces it) is covered by `TestRealContractLoads`.
- [ ] T079 [REVIEW] Final independent review against the spec: an SC-001..SC-011 audit table with the
  command and captured output for each criterion.
  PENDING-INDEPENDENT-REVIEW: producer-prepared SC-001..SC-011 audit table with commands and output in `docs/zero-gap/n7s5/T079-sc-audit.md`.
- [ ] T080 Commit and push the umbrella and every touched NON-SITE module through the `commit` wrapper
  (explicit staging, pre-push gates green, no force-push). `milosvasic.ru` self-publishes on push and
  `vasic.digital` triggers a Pages build, so any push to either site module is an operator decision, and every gitlink bump is too.

  NOT DONE BY DESIGN (S5): commits are on branch `n7-010-complete` only; nothing was pushed or merged.
---

## Dependencies & Execution Order

- Phase 1 → Phase 2 → everything else. T006 depends on T002; T014 on T001; T012–T014 are independent of T006–T008.
- T009 gates T010+ consumers; T015 gates T016 and later consumers of the evidence chain.
- **US1 (Phase 3) is the MVP.** T017 → T018; T019–T034 are independent classes (parallel after T017/T018);
  T035 after T017; T081 after T037; T036 after T019–T034 (T032 as COULD-NOT-INSPECT until T052, re-swept by
  T087); T084 (early live-register migration + roster ratification) after T081, BEFORE T038; T038 after
  T036 AND T084. T032 needs T052's data (stub first; T087 re-sweeps it).
- **US2 (Phase 4)** needs a seeded, MIGRATED register (T038, itself gated on T084) and the verify script +
  closure procedure (T039, T042) before any wave starts; T040/T041 guard the PUSH PATH (FR-023, FR-021)
  and are not preconditions for closing an item, though the protocol's step (b) still calls
  `scripts/zero-gap-verify.sh` (T039) per item. Closure waves T043–T049, T088–T090 are parallel per
  category with ONE committer per repository and explicit-path staging; T085/T086 feed the `security`
  wave (T043).
- **US3 (Phase 5)** T052 first, then T087 (coverage re-sweep; cycle-2 findings only), then T053, then
  T054–T060 in parallel; T061 last.
- **US4 (Phase 6)** T062–T063 independent; the push-path order is serial: T040 → T041 → T062 → T065 (T065
  is the LAST task touching the push path, not the only one — T040/T041/T062 precede it per the Global
  Constraints push-path rule).
- **US5 (Phase 7)** T082 (T014 finding N3 fix) → T068 → T069 → T071; T083 (first tracked anchor.json,
  Operator-blocked) before T068's `--verify` and before T074; T070 parallel; T073 after all closure waves
  — T051 re-checks the EVIDENCE PAIRS captured at each item's closure time (Phase 4 only), while T073
  RE-RUNS the checks themselves for every closed item after Phase 5–7 work, reopening on disagreement
  (SC-004).
- Phase 8 last; T074 needs every wave finished, the register frozen-eligible, and T083's anchor committed.

## Parallel Example: Phase 3 classes

```text
Subagent A: T019 stale-figures      Subagent B: T020 vacuous-gates     Subagent C: T021 unproven-checks
Subagent D: T022 pointer-drift      Subagent E: T023 content-boundary  Subagent F: T024 live-vs-source
(each owns only its own class file + corpus; no shared files; the runner contract from T017 is fixed)
```

## Implementation Strategy

1. **MVP**: Phases 1–3 → a complete, deterministic register with measured recall (stop and validate;
   operator checkpoint at T038, gated on T084's early migration + roster ratification).
2. **Increment**: Phase 4 closure waves — value is items reaching zero unexplained; Phase 5–7 add coverage, evidence hardening and drift detection in parallel streams.
3. **Never**: hand-implement outside `/speckit-superspec-execute`; skip a RED; edit a third-party gitlink; install the timer or bump a gitlink unasked; touch the live workshop binary (`platform/bin`).
4. Each task ends with: captured RED, captured GREEN, independent review where marked, explicit-path commit through the wrapper.
5. **RECOMMENDED FIRST WAVE** (operator-endorsed order, 2026-09-26): (1) T082 — fix T014 finding N3;
   (2) T084 — roster rows + early live-register migration (resolves the T038-vs-register-cli.md deadlock,
   operator ratifies the 8 prefixes); (3) T038 — seed/checkpoint/freeze; (4) T039+T040+T042 in parallel,
   then T041; (5) T043, T044, T046 (disjoint files, highest severity); (6) T045 then T047 serially (both
   edit the lockstep carriers and the claim ledger); (7) T048/T049 last.
