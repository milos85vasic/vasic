<!--
SYNC IMPACT REPORT — .specify/memory/constitution.md (temporary review scratch)
Version change: 1.6.0 -> 1.7.0 (MINOR: new sections added covering every owned
sub-project as constitution content; no principle removed or redefined).
Added sections: Project Structure (exhaustive sub-project directory map);
Owned Submodules (roster derived from .gitmodules / helix-deps.yaml);
Sub-Project Constitutions (each sub-project's binding summary + local gate
surface + single-source-of-truth rule); Amendment Procedure (per-submodule
propagation + gitlink+manifest pairing); CI/CD Policy (root + per-submodule);
Local Gate Suite (gate table); Verification Scripts (registry table);
Testing Strategy; Deploys; Governance (authority, push, independent review,
compliance); Honest Boundaries; Host Capability.
Changed sections: Governance Fidelity (fleet re-derived to 23 declared
gitlinks / 22 helix-deps.yaml entries / 20 owned + 1 governance source +
2 third-party); footer version line.
Removed sections: none.
Deferred: none.
-->
---
version: 1.7.0
ratified: '2026-08-26'
last_updated: '2026-11-29'
---

# vasic Constitution

This project constitution EXTENDS the universal Helix Constitution mounted at
`submodules/constitution/`. It never weakens or overrides an inherited clause —
where the two disagree, the submodule wins. Measured 2026-11-29 at pin
`0d9e638f69d9`: **13,174 lines, 281 `### §` anchors** (`Constitution.md` blob
`d95bf0c4f47c…`, 1,804,638 bytes, sha256 `b9e438c95e7a7fd3…`). Canon also
carries anchors in a bold-opener form that a `### §` count omits — the bare
count is a floor, not the census. Re-derive rather than trusting these figures:
the pin moves, and recent moves have changed the corpus.

**Single source of truth.** This file, `.specify/memory/constitution.md`, is
the constitution for the `vasic` umbrella root AND for every sub-project
listed below. Each sub-project binds to this document as its governing
authority; sub-project-specific rules are recorded here, not duplicated into
per-submodule copies that could drift. Where a sub-module has its own carriers,
those carriers point back to this document via the `## INHERITED FROM `
pointer (§11.4.35 invariant 6).

## Core Principles

### Evidence-Based Claims

Every assertion MUST be backed by verifiable evidence. Never guess, assume, or
fabricate. Constitution §11.4 applies — no bluffing, no speculation disguised
as fact.

A claim measured on one member of a set is NOT a claim about the set. Enumerate
the set from its authoritative source rather than from a hand-written list; a
hardcoded list silently goes stale the moment the set grows. When a number is
reported it MUST be a count of things that were listed, never a line count from
a text search.

When a previously stated figure turns out to be wrong, it MUST be withdrawn
explicitly rather than quietly replaced, and the reason recorded.

### Honest Instruments

A check that cannot run MUST report that it could not run. It MUST NOT report
success, and it MUST NOT report failure. Three states are mandatory and
distinct:

- `0` — the condition was checked and holds
- `1` — the condition was checked and is violated
- `2` — the condition could NOT be checked

Collapsing state 2 into state 1 makes a broken tool accuse a healthy codebase.
Collapsing it into state 0 makes a broken tool certify code nobody inspected.
Both are release blockers. A missing credential, an unreachable service, a
saturated backend, or a crashed helper are all state 2.

Rationale: this exact conflation has been found and fixed four separate times
in this repository — in the index doctor's exit contract, in the constitution
sweep's step-1 handling, in the deploy script's live-link validator, and in
the governance cascade verifier. It is the most frequently recurring defect
class here, which is why it is a principle rather than a style note.

### Governance Fidelity

All governance carriers (`CLAUDE.md`, `AGENTS.md`, `QWEN.md`, `GEMINI.md`)
MUST stay in lockstep — byte-identical below their per-agent header. The
constitution submodule is the single source of truth; no carrier may weaken or
override a universal clause.

Every owned submodule MUST carry the four carriers, each opening with a real,
non-fenced `## INHERITED FROM ` pointer heading (§11.4.35 invariant 6). The
fleet is DERIVED from `.gitmodules` and `helix-deps.yaml`, never hardcoded.
Re-derive the roster with:

```
git config -f .gitmodules --get-regexp 'submodule\..*\.path'
bash scripts/verify-governance-cascade.sh
```

### Isolation by Default

Mutation-paired gates catch regressions. Every new gate MUST have a paired
mutation proving it FAILS when the thing it guards is broken. A gate that has
never been observed failing is not known to work.

An assertion that greps a file for a string is not a test — it checks that code
*mentions* something, not that it *does* it. Such an assertion stays green
while the behaviour it claims to cover is deleted. Assertions MUST execute the
behaviour and check the observable result.

A mutation proof that exercises only sandboxed copies can go green over an
instrument that cannot start at all; proofs MUST include at least one case that
runs the real entry point end to end.

No naked writes — every destructive operation requires a hardlinked backup
first (§9).

### Comprehensive Documentation

`CONTINUATION.md` exists at the repository root and MUST be updated in the
same commit as any non-trivial state change (§12.10).
`scripts/continuation-check.sh` enforces this mechanically and is three-valued
per **Honest Instruments**.

Every architectural decision is recorded. Honest boundaries — gaps are stated
openly, never hidden. A document that states a status MUST name the command
that re-derives it, so the reader can tell a current fact from a stale one.

### Environment Adaptability

No file in this repository may freeze an assumption about the machine it runs
on. Paths, service managers, package layouts, CPU and memory limits, model
names, vector dimensions, endpoints, ports, container runtimes and GPU vendors
MUST be DERIVED at run time, with an environment variable available to
override the derivation when detection is wrong.

A tuned value MUST be computed from measured host facts and MUST print its
inputs so the arithmetic can be audited. A recommendation that returns the same
number regardless of the host has failed this principle even when the number
happens to be right.

`scripts/audit-environment-assumptions.sh` enforces this class. Its allow-list
entries each carry a `REASON:` or `BASELINE:` comment; a baseline is a recorded
debt, never a justification, and baselined files are printed on every clean run
so the tree can never go quietly green over known breakage.

### Authored Curriculum

A published knowledge area MUST be an AUTHORED subject with a stated scope,
not a token a miner happened to isolate. Extraction MAY propose candidates; it
MUST NOT publish them.

Three rules follow, and each is testable:

- An area MUST carry a title, a summary and tags that a reader recognises as a
  SUBJECT. A single word lifted from a transcript is not a subject.
- An area MUST be ON-DOMAIN for the curriculum that publishes it. A curriculum
  about AI and IT publishes AI and IT areas; relevance MUST be measured and
  reported, not assumed from the fact that the words appeared in the source
  material.
- An area MUST carry the material that makes it teachable — lessons, an
  end-of-area assessment, and the materials the lessons cite — or it MUST NOT
  be published. An area with nothing behind it is a promise the interface
  cannot keep.

The reference implementation is `ai_interviewing`: one authored document per
area, numbered, each paired with a question bank at the same number. Fixing
this by improving the miner is forbidden; the miner is not the problem.

### Published Means Served

An API MUST NOT advertise a resource it will refuse to serve. If a listing
includes an item, the item's own route MUST return it — or the listing MUST
exclude it and say, in its own payload, how many were withheld and why.

A refusal MUST carry enough for the caller to render something honest: at
minimum the resource's name and the reason. A page that can show a name and
shows an opaque identifier instead has failed this principle even when the
underlying gate is correct.

### Derived Presentation

Visual identity MUST be DERIVED from the seeded token pipeline, never hand
painted into a consuming application. A colour written directly into a
consumer's stylesheet defeats the derivation for every other consumer and
every other seed.

- A widened or corrected token set is NOT delivered until a consumer has
  regenerated from it and the change is measurable in what that consumer
  SERVES. A token-level measurement is evidence about tokens, and MUST NOT be
  reported as evidence about the interface.
- Accessibility floors are GATES. When a derived colour fails a contrast
  floor, the DERIVATION moves; the floor never does.
- A palette gate MUST measure a property a human would recognise as the
  complaint — hue spread, chromatic share — and MUST be provable against the
  artefact that motivated it.

### Standalone Cloneable

Every owned module MUST be cloneable, buildable and runnable on its own,
outside this umbrella. A module that only works because a parent checkout
happens to be present is not a module.

- Every dependency MUST be DECLARED inside the module — in its own manifest,
  its own `.gitmodules`, or its own bootstrap — never resolved by a relative
  path that escapes the repository undeclared.
- A remedy printed to an operator MUST be runnable in the context that printed
  it. A setup script that emits an impossible command is worse than one that
  emits none, because it sends the reader after a fault that does not exist.
- A module MUST ship a repeatable standalone check with a paired mutation, so
  cloneability cannot regress silently.

### Source Is Not Served

A measurement of SOURCE is not evidence about the SERVED product, and MUST
NEVER be reported as one. Every claim about behaviour MUST state which
population it measured: the artefacts on disk, the process in memory, or the
running product on the wire.

The rule is symmetric. An in-process pass is a legitimate result and MUST be
labelled as one; it is not a lesser measurement, it is a measurement of a
different thing. `rm -rf` before copy, never `cp -a` into an existing
directory.

### A Snapshot Licenses Only Itself

A process holding a cached copy of external state MUST NOT assert a DETERMINED
NEGATIVE about that state once the copy may be stale. It MUST detect staleness
and return could-not-determine, naming what changed.

The remedy is not to reload constantly. It is to know what the snapshot
licenses. Positive assertions about held data remain valid; negative assertions
about the world do not. Distinguish "no source configured" from "source unread"
from "source changed" — collapsing them turns a known state into a fault.

### A Gate's Population Is Part of Its Claim

The SET a check covers MUST be justified independently of the count it
produces, and stated in its output. A change to a population MUST be defensible
before its effect on the result is known.

No amount of rigour inside a check catches a check aimed at the wrong set.
Therefore: an absence assertion MUST first establish its subject set is
non-empty; and when a population is widened, the justification MUST be written
down BEFORE the new count is read. If you find yourself adding a case and then
checking whether the number moved, you are tuning to a result.

### An Exemption Is a Claim That Can Expire

Every exemption, baseline row, waiver and declared condition is a CLAIM ABOUT A
FILE at a moment in time. Changing the file can falsify it silently. A declared
condition MUST carry its evidence, its reason, and who may lift it — and MUST
be re-validated whenever its subject changes.

Corollary: a baseline is recorded DEBT, not a justification, and MUST be
re-derived before it is counted. A row fixed upstream and never pruned
overstates debt exactly as a stale exemption understates it.

### A Screen's Precision Is Not Its Recall

A check's finding is evidence about the rows it FLAGS and evidence about
nothing else. A clean row is not a cleared row unless the check's recall has
been measured. Any claim of the form "N defects exist" derived from a screen
MUST state the screen's recall or declare it UNKNOWN.

### A Gate Cannot See a Displacement Larger Than Its Window

A check that compares an item to its NEIGHBOURS detects local error and is
BLIND BY CONSTRUCTION to global error. Any instrument with a bounded comparison
window MUST state that bound in its output, and MUST NOT be read as evidence
about displacement beyond it.

### A Rule Enforced by Nothing Is Not a Rule

A constraint that no instrument checks is a comment, and it MUST NOT be
recorded in a form that implies it was verified. Every stated rule MUST name
the check that enforces it, or state explicitly that none exists.

### Reproduce Before Repairing

A repair MUST begin by reproducing the defect and confirming its MECHANISM, not
merely its symptom. Where a brief asserts a cause, the assignee MUST verify
that cause and report a contradiction rather than implement against it.

An instruction to implement gets a thing built; an instruction to verify-then
implement gets it built or gets the brief corrected.

### Never Mutate Shared State With a Whole-Tree Command

No actor may run a command whose effect is unbounded across a working tree that
other actors are writing. Every write MUST re-read its target immediately
beforehand and MUST touch only the fields it owns.

Therefore a post-write verification MUST diff against the file's CURRENT
content, never against the copy the writer began from. A regeneration step with
no narrow mode is this hazard in permanent form.

### Shared-Tree Discipline Is Wider Than `stash`

The rule above is not about one command. On a tree other actors write, `git
checkout -- <path>`, `git restore`, `git stash`, `git clean` and a blind
`git add -A`/`git add .` are all unbounded across the tree. Therefore: stage
EXPLICIT paths; run a paired mutation on a throwaway COPY with trap-restore,
never on shipped source; commit handoff state early; and when a commit-time
stash is unavoidable, isolate by pathspec and confirm the pop restored what the
stash held. The `commit` wrapper runs `git add .`, so `.gitignore` MUST be
accurate first and a dirty submodule MUST be reviewed before the wrapper runs.

The PreToolUse guard (`scripts/verify-pretooluse-guard.sh`) blocks force-push,
`--no-verify`, privilege escalation and host-power commands; it was measured
2026-09-25 NOT to block the commands above (`checkout --`, `restore`, `stash`,
`clean -fd`, `add -A` all returned rc 0; `push --force` returned rc 2), so
this rule is enforced by discipline and review only.

### A Statistic a Fix Can Overshoot Requires a Two-Sided Check

Where a gate drives a measured statistic toward a target, the check MUST bound
it in BOTH directions and MUST prove both arms. A one-sided check on a
correctable statistic actively selects for its inverse.

A metric optimised against becomes a target, and the cheapest way to satisfy a
one-sided bound is usually to overshoot it. A paired control proving the gate
still PASSES a legitimate population is therefore mandatory, so that "catches
the defect" is proved separately from "rejects everything".

### A Restart Runs What Was Built

A service start, restart or deploy MUST refuse to run a stale or dirty-tree
build, and the artifact it runs MUST carry a stamp naming the source it was
built from. A restart that never rebuilds is a redeploy of the past.

The guard is `ensure_fresh_server` / `prepare_fresh_server` /
`commit_prepared_server`, refusing a dirty input tree (including `replace`
module directories, embed assets and hidden git state) and stamping
`build=<sha>-<utc> dirty=<bool>` into `/api/health`. The override
(`WORKSHOP_SKIP_SERVER_FRESHNESS`) is permitted only for throwaway
`workshop-oomprobe-*` projects.

A prover or test that runs a real start script MUST NOT be able to replace a
live, mounted binary: it MUST hash the live artifact before and after each
case, abort on the first change, and use throwaway containers only.

### A Capability With Measured Harm Ships Off

A capability whose measured error rate violates a stated success criterion MUST
default to OFF, and its default MUST be enforced by a gate, not by a comment.
Turning it on is an operator decision that cites the measurement.

### Non-Readable Is Indistinguishable From Nonexistent

A response to a caller who may not read a resource MUST be byte-identical, in
body and headers, to the response for a resource that does not exist, and the
authorization lookup MUST run before the existence verdict. Anything else is an
existence oracle.

Every `/api` route MUST be classified in a route-authorization guard test. QA
banks MUST sign in with a dedicated non-seed account and pass secrets by stdin
or a required environment variable, never a literal, and PASS MUST NOT be
derived from a client exit code alone.

### Security Headers Come From the Served Bytes

A content-security policy, cookie attribute or transport header MUST be derived
from what is actually served on the actual connection, not from a configuration
copy of it.

- The CSP MUST hash the inline scripts of the exact `index.html` bytes served,
  from an atomically swapped immutable snapshot; a stale hard link fails
  closed.
- The session cookie's `Secure` flag MUST follow the real connection;
  `X-Forwarded-Proto` MUST NOT be trusted, and logout MUST use the same
  attributes.
- HSTS MUST be sent only over TLS to a public dotted DNS name, never
  `localhost`.
- Security headers MUST appear on EVERY response class (200, 206, 304, 4xx,
  405, HEAD, compressed, panic-500, SPA fallback).
- ETags MUST be per content-coding (`-br`), `If-None-Match` translated,
  `If-Range` never translated. Authenticated API assets are `private,
  no-cache` by design and carry no ETag.

### A Cache in Front of a Filtered Read Re-Runs the Filters

A cache MUST NOT return a result without re-applying redaction, publication and
access checks on every hit, stale hits included; its key MUST include the data
generation; errors, timeouts and panics MUST NOT be cached. Detached work
behind a cache MUST be bounded and its panics recovered.

### The Content Boundary Is a Standing Invariant

Nothing from a private module may enter a public repository, and a boundary
gate MUST state its corpus fingerprint and its recall on every run. Naming a
private path is permitted; copying what is inside it is not. Public history is
not editable after a push.

`scripts/verify-content-boundary.sh` is RED BY DESIGN: it exits 1 today over
rows an operator must read. It MUST NOT be silenced by allow-listing a class —
an allow-list entry hides the row from the next reader — and a smaller number
after a subtraction pass is not a cleanup. Gates over "the repository" MUST
state whether they scan untracked-not-ignored files; the write-to-`git add`
window is a blind spot the boundary gate found in itself.

### Stage the Pointer and Its Manifest Together

A gitlink bump and the `helix-deps.yaml` ref that records it MUST land in ONE
change. `scripts/verify-manifest-pins.sh` (cascade C9) compares the manifest to
the INDEX, so staging one without the other fails it — correctly — and it has
caught this four times. A ref comment that restates a sha goes stale on the
next bump; a comment MUST say "current" and be re-derived, not carry a bare sha
as if it were live.

The constitution pin is a standing operator decision, not a task that
completes. Under the standing authorization recorded in the carriers (2026-09-09)
an agent MAY fast-forward `submodules/constitution` and NOTHING else, ONLY when
`merge-base --is-ancestor` is TRUE and `rev-list --left-right --count` shows 0
divergent, ONLY via `git merge --ff-only`, reporting the `diff --stat` and
re-measuring `Constitution.md` (blob, lines, anchors, bytes, sha256) on BOTH
sides — corpus neutrality is a measurement, not a property. Nothing is ever
pushed to the constitution repository. Every other gitlink needs a per-bump
operator decision.

### A Decision, Once Executed, Updates Its Carriers

A reversal or an executed operator decision MUST edit every document that
asserts the old state, in the same commit. A carrier that describes the
pre-decision world cannot be told from a false one.

Figures in carriers MUST be re-measured before restating, and a stale figure is
WITHDRAWN in place with its reason, never replaced.
`scripts/verify-claim-ledger.sh` (§11.4.266) re-measures recorded claims and is
the enforcement point for the class it covers; a claim it does not cover has no
enforcement and, under §11.4.266, is a release blocker until a ledger row covers
it.

### Shell Idioms Must Survive `pipefail`

Under `set -o pipefail`, a check MUST NOT be written `producer | grep -q
PATTERN`. `grep -q` exits on first match, the producer receives SIGPIPE, and
the pipeline reports failure for a condition that holds. Use `grep -q PATTERN
<<<"$var"` or capture first.

State which claim you tested.

### Quality Over Speed

60% RAM cap on heavy work. TDD where possible. Lint and typecheck before
claiming done. No shortcuts that compromise integrity.

Never edit a shell script while it is executing — bash reads scripts lazily and
a live edit makes the running shell execute garbage. Never commit while another
agent is writing; a blind `git add .` has already been caught about to roll
back three submodule pins and to re-introduce a cyclic gitlink that had been
deliberately removed.

### Sub-Projects Are Bound to This Constitution

Every sub-project listed in **Project Structure** is governed by this single
constitution file. Sub-project rules are recorded here as the single source of
truth; they are NOT re-implemented per sub-module in a way that could drift.
Where a sub-module carries its own governance files, those files extend — and
never weaken or override — this document. Any amendment touching a sub-project
MUST be made here first, then propagated per **Amendment Procedure**.

## Project Structure

The vasic umbrella monorepo owns two personal/portfolio sites, a curriculum
platform, AI services, shared tooling, and a set of owned submodules. The
submodule roster is derived from `.gitmodules` and `helix-deps.yaml` (see
**Owned Submodules**), never hardcoded.

### Site sub-projects

- **vasic.digital/** — committed static HTML served as-is (no build step);
  provider-side Pages `build_type: legacy`; contains zero workflow files, so it
  is non-compliant at the provider level with no file-level remedy
  (§11.4.156); re-measured status via `scripts/verify-provider-ci.sh`.
- **milosvasic.ru/** — Jekyll source; rendered `_site/` is git-ignored and
  untracked (`git -C milosvasic.ru ls-files _site` returns 0 files); self
  publishes on push via `.github/workflows/pages.yml` (ACTIVE, do not disable;
  `build_type: workflow`, sole publish path for the live production site);
  local builds run in a container:
  `_tools/containers/bin/site-build -workload jekyll` (§11.4.76, Containers
  submodule).

### Curriculum platform

- **workshop/** — PRIVATE submodule (`vasic-digital/workshop_curriculum`).
  Angular SPA (`platform/frontend`) + Go backend (`platform/backend`), served
  from the podman container `workshop-curriculum_platform_1` on port 8087 by
  default (discovered, not fixed — `_tools/containers/cmd/port-discover`).
  Answering is OFF by default.

### AI / interviewing sub-projects

- **ai_interviewing/** — PRIVATE submodule (`vasic-digital/ai_interviewing`).
  Go (gin) `aicur` + Angular, run as a native binary (`platform/bin/aicur`),
  HTTP 8099 / HTTPS 8445 by default with port fallback.

### Tooling sub-projects

- **_tools/gen/** — Go generator rendering localized pages and the Atom feeds
  for both sites.
- **design-system/** — shared per-brand tokens and component CSS;
  `motion.js` is canonical here and copied to both sites.
- **_tools/containers/** — container workload consumer (site-build via
  `submodules/containers`, §11.4.76); `cmd/site-build/main.go`,
  `compose/compose.sites.yml`, `compose/jekyll-build.sh`.
- **_tools/helixtranslate-container/** — tracked `Containerfile`,
  `Containerfile.translator`, `run.sh` (first committed 2026-06-26); no
  reference to `submodules/containers` or `digital.vasic.containers` anywhere
  under that directory.
- **_tests/** — Playwright plus self-validating harness; gate 6 runs Playwright
  chromium (excluding the all-language crawl specs, which run at deploy time via
  `_tools/deploy-langs.sh`).
- **specs/** — Spec Kit feature specifications 001–027.
- **_content/** — English source content; `_content_<lang>/` siblings for
  translations.

### Owned submodule directories (top-level)

- **design-toolkit/** — public reusable; GitHub origin public, GitLab mirror
  private (synced, lag zero as of 2026-09-08).
- **monetization/** — PRIVATE submodule (`vasic-digital/monetization`).

### Nested submodules under `submodules/`

- `submodules/constitution/` — universal Helix Constitution (governance SOURCE,
  head of the cascade, not a consumer).
- `submodules/containers/` — containers module mandated by §11.4.76.
- `submodules/LLMProvider/` — LLM provider backend.
- `submodules/RAG/` — retrieval-augmented generation module.
- `submodules/verdict/` — verdict module (extracted from workshop).
- `submodules/passage/` — passage module (extracted from workshop).
- `submodules/superspec/` — third-party (upstream `WangX0111/superspec`), out
  of scope per §11.4.156(C).
- `submodules/curriculum-kit/` — curriculum kit.
- `submodules/qa/` — HelixQA.
- `submodules/challenges/` — challenges.
- `submodules/doc_processor/` — DocProcessor.
- `submodules/llm_orchestrator/` — LLMOrchestrator.
- `submodules/llm_provider/` — LLMProvider.
- `submodules/llms_verifier/` — LLMsVerifier.
- `submodules/security/` — security module.
- `submodules/vision_engine/` — VisionEngine.
- `submodules/_private/` — milosvasic_ru_private.
- `submodules/qa-wt-base/` — QA weight base.
- `submodules/qa-wt-creds/` — QA weight credentials.

### Nested submodule directories under `workshop/`

`workshop/` itself contains nested gitlinks (agents, docs, evidence, generators,
knowledge, mcp, proposed, qa, scripts, upstreams, etc.). These are governed by
this constitution through the workshop binding, not re-declared here.

## Owned Submodules

`.gitmodules` declares **23** gitlinks. `helix-deps.yaml` records **22**
entries (the root-mounted own-org dep per §11.4.31; the constitution submodule
itself is the governance source, not a consumer entry). C1 classifies the fleet
from evidence as **20 owned, 1 governance source (`submodules/constitution`),
1 third-party (`submodules/superspec`)**, plus **2 third-party / additional
entries** not in the owned set. Re-derive rather than reading this roster:

```
git config -f .gitmodules --get-regexp 'submodule\..*\.path'
bash scripts/verify-governance-cascade.sh   # C1 classifies the fleet from evidence
bash scripts/verify-manifest-pins.sh        # C9 standalone: refs vs gitlinks
```

Every owned submodule:

- MUST carry the four governance carriers (`CLAUDE.md`, `AGENTS.md`, `QWEN.md`,
  `GEMINI.md`), each opening with a real, non-fenced `## INHERITED FROM `
  pointer heading (§11.4.35 invariant 6).
- MUST be cloneable, buildable and runnable on its own, outside this umbrella
  (**Standalone Cloneable**).
- MUST declare every dependency inside itself — in its own manifest, its own
  `.gitmodules`, or its own bootstrap — never resolved by a relative path that
  escapes the repository undeclared.
- MUST bind to this constitution file as its single source of truth; no
  sub-module governance file may weaken or override a clause here.

The two PRIVATE owned submodules are `workshop` and `ai_interviewing`; nothing
from them may enter this public repository (**The Content Boundary Is a Standing
Invariant**). `monetization` is also PRIVATE. All other owned submodules are
public.

## Sub-Project Constitutions

Each sub-project below binds to this constitution as its single source of
truth. The entries state the binding rules, the local gate surface, and the
single-source-of-truth rule for that sub-project. No sub-project re-implements
these rules locally.

### vasic.digital — static site

- **Nature:** committed static HTML, no build step.
- **Pages:** provider-side `build_type: legacy`; every push triggers a
  provider-generated `pages build and deployment` run; zero workflow files in
  the repo; non-compliant at provider level with no file-level remedy
  (§11.4.156); status re-measured on demand by `scripts/verify-provider-ci.sh`.
- **Constitution binding:** this file; carriers (`CLAUDE.md`, `AGENTS.md`,
  `QWEN.md`, `GEMINI.md`) point here via `## INHERITED FROM `.
- **Gate surface:** gates E, 0–6 from `scripts/pre-push-gates.sh` apply to the
  umbrella root and cover `vasic.digital/` content as part of the tree.

### milosvasic.ru — Jekyll site

- **Nature:** Jekyll source; `_site/` git-ignored and untracked; self-publishes
  on push via `.github/workflows/pages.yml` (ACTIVE, `build_type: workflow`,
  sole publish path — must NOT be disabled).
- **Local build:** `_tools/containers/bin/site-build -workload jekyll`
  (§11.4.76).
- **Constitution binding:** this file; documented deviation from §11.4.156 taken
  for production uptime — NOT an override (no override vocabulary exists under
  §11.4.156); never written up as one.
- **Gate surface:** gate 6 (Playwright chromium) requires a built `_site`;
  without it gate 6 reports rc 2 (could not determine), never a pass.

### workshop — curriculum platform (PRIVATE)

- **Nature:** Angular SPA + Go backend; podman container
  `workshop-curriculum_platform_1`; port discovered via
  `_tools/containers/cmd/port-discover`; answering OFF by default.
- **Content boundary:** PRIVATE — nothing from `workshop/` may be copied into
  this public repository; naming a path is permitted, copying content is not.
- **Constitution binding:** this file through the workshop binding.
- **Gate surface:** local gates E, 0–6 apply to umbrella-owned files;
  workshop-internal gates live in `workshop/` and are enforced there.

### ai_interviewing — AI interviewing (PRIVATE)

- **Nature:** Go (gin) `aicur` + Angular; native binary `platform/bin/aicur`;
  HTTP 8099 / HTTPS 8445 with port fallback.
- **Content boundary:** PRIVATE — same rule as `workshop`.
- **Constitution binding:** this file through the ai_interviewing binding.
- **Gate surface:** local gates live in `ai_interviewing/`; umbrella gates
  cover only umbrella-owned files.

### design-toolkit — shared reusable (PUBLIC)

- **Nature:** public reusable design toolkit; GitHub origin public, GitLab
  mirror private; mirrors synced (lag zero, 2026-09-08).
- **Constitution binding:** this file; carries `upstreams/gitlab.sh` (no longer
  `.disabled`); origin pushes to both hosts.
- **Gate surface:** `verify-submodule-remote-sync.sh` probes `origin` only;
  the GitLab mirror is NOT probed by any gate — a gate reading CURRENT about
  GitHub says nothing about the mirror.

### monetization — monetization (PRIVATE)

- **Nature:** PRIVATE submodule (`vasic-digital/monetization`).
- **Content boundary:** PRIVATE — same rule as `workshop`.
- **Constitution binding:** this file through the monetization binding.

### _tools/gen — Go generator

- **Nature:** renders localized pages and Atom feeds for both sites.
- **Gate surface:** gate 1 (Go unit tests: `cd _tools/gen && go test ./...`),
  gate 2 (hardcoding audit builds the generator).

### _tools/containers — container workload consumer

- **Nature:** consumes `submodules/containers` per §11.4.76; `cmd/site-build/`
  and `compose/`.
- **Constitution binding:** this file; any hand-rolled runtime/lifecycle/
  orchestration logic around a container file is forbidden (reinventing compose
  orchestration in-project); a `Containerfile` recipe itself is not a violation.

### _tests — Playwright harness

- **Nature:** Playwright plus self-validating harness.
- **Gate surface:** gate 6 runs Playwright chromium; `run-harness-selfvalidation.sh`
  is three-valued per Honest Instruments.

### specs — Spec Kit features

- **Nature:** feature specifications 001–027.
- **Constitution binding:** every feature must flow through
  Constitution → Specification → Brainstorming → Planning → Task Decomposition →
  Execution → Review (`/speckit.*` pipeline) before code is written.

## Amendment Procedure

Amendments to this constitution are made through the Spec Kit constitution
workflow (`/speckit-constitution`), which MUST:

1. Re-measure every factual claim before restating it; record a Sync Impact
   Report at the top of this file.
2. Propagate consequences to the Spec Kit templates and runtime guidance docs.
3. Leave no unexplained placeholder tokens.
4. Call out a factual correction in the report rather than silently applying it.

### Versioning policy

Semantic versioning of governance:

- **MAJOR** — a principle is removed, or redefined in a backward-incompatible way.
- **MINOR** — a principle is added, or guidance is materially expanded.
- **PATCH** — clarifications, wording, typo and factual corrections that change
  no rule.

### Per-submodule propagation

An amendment touching a sub-project MUST be made here first, then propagated to
that sub-module's carriers and any sub-module-local governance file. A gitlink
bump and the `helix-deps.yaml` ref that records it MUST land in ONE change
(`scripts/verify-manifest-pins.sh`, cascade C9).

The constitution pin (`submodules/constitution`) is a standing operator
decision, not a task that completes. Under the standing authorization recorded
in the carriers (2026-09-09): an agent MAY fast-forward `submodules/constitution`
and NOTHING else, ONLY when `merge-base --is-ancestor` is TRUE and
`rev-list --left-right --count` shows 0 divergent, ONLY via `git merge
--ff-only`, reporting the `diff --stat` and re-measuring `Constitution.md`
(blob, lines, anchors, bytes, sha256) on BOTH sides. Nothing is ever pushed to
the constitution repository.

Every other gitlink needs a per-bump operator decision.

## CI/CD Policy

Remote CI is disabled at the umbrella root per §11.4.156. `.github/workflows/ci.yml`
is renamed to `ci.yml.disabled`; enforcement is a local pre-push hook:

```
bash scripts/pre-push-gates.sh --install
```

The hook MUST be installed on fresh clones — `.git/hooks/` is not tracked by git,
so a fresh clone has zero enforcement until that command is run, and `git push
--no-verify` bypasses it. This cost is stated plainly rather than buried.

**milosvasic.ru** keeps its active deploy workflow (`pages.yml`) as a
**documented deviation** for production uptime. It is NOT an override —
§11.4.156 forbids overrides ("No escape hatch"), and it must never be written up
as one. Verified basis: the GitHub Pages API reports `build_type: "workflow"`,
making that workflow the sole publish path.

**vasic.digital** is non-compliant at the **provider** level with no file-level
remedy: it triggers `pages build and deployment` runs on every push while
containing zero workflow files.

**No new CI may be added.** Introducing an active workflow is a release blocker.

## Local Gate Suite

`scripts/pre-push-gates.sh` registers 8 gates (the registry in
`scripts/check-registry.tsv` holds many more checks that are not pre-push
gates). A SKIP is never a PASS; `PREPUSH_STRICT=1` converts skips to failures
for release use.

| ID | Gate |
|----|------|
| E  | §11.4.156(E) — no active root CI config tracked |
| 0  | hardcoded path audit |
| 1  | Go unit tests (`_tools/gen`) |
| 2  | hardcoding audit (builds the Go generator) |
| 3  | HelixTranslate reproducibility self-test |
| 4  | portfolio §1.1 data-integrity self-validation |
| 5  | harness self-validation (§11.4.170 visual + §11.4.168 export) |
| 6  | Playwright chromium, excluding the all-language crawl |

## Verification Scripts

Governance and adaptability instruments (the full list is `scripts/check-registry.tsv`).
Each is three-valued per **Honest Instruments**.

| Script | Verifies |
|---|---|
| `scripts/verify-all-constitution-rules.sh` | full constitution gate sweep |
| `scripts/verify-governance-cascade.sh` | §11.4.32 step 1 — carriers cascade to every owned submodule |
| `scripts/continuation-check.sh` | CONTINUATION.md has not gone stale (§12.10) |
| `scripts/audit-hardcoded-paths.sh` | no machine-specific absolute paths |
| `scripts/audit-environment-assumptions.sh` | no frozen host assumptions |
| `scripts/verify-provider-ci.sh` | provider-side CI triggers that file checks cannot see |
| `scripts/ollama-tune.sh` | local inference concurrency, derived from host facts |
| `scripts/lumen-index-doctor.sh` | semantic index integrity |
| `scripts/verify-manifest-pins.sh` | every `helix-deps.yaml` ref equals its gitlink (C9) |
| `scripts/verify-submodule-remote-sync.sh` | gitlinks vs their `origin` — the only remote-facing check |
| `scripts/verify-content-boundary.sh` | private content in public files (RED BY DESIGN) |
| `scripts/verify-claim-ledger.sh` | re-measures recorded claims (§11.4.266) |
| `scripts/verify-pretooluse-guard.sh` | the wired forbidden-command guard actually refuses |
| `scripts/verify-check-registry.sh` | every check has a paired proof; `--run-proofs` executes them |

## Testing Strategy

Run the full local suite via `bash scripts/pre-push-gates.sh`. The individual commands:

```bash
cd _tools/gen && go test ./... && cd -        # Go unit tests (generator)
bash _tools/audit-hardcoding.sh               # hardcoding audit
bash _tools/translate/reproducibility-selftest.sh
bash _tools/portfolio/self-validate.sh
bash _tests/run-harness-selfvalidation.sh     # harness self-validation
```

Playwright (chromium) requires `npm ci` and `npx playwright install chromium` inside
`_tests/`, plus a built `milosvasic.ru/_site`.

## Deploys

Driven by `bash _tools/deploy-langs.sh`. Regenerates EN plus every complete language into both
site submodules, commits and pushes each site only when something changed, then validates live
sites. `--dry-run` previews without committing.

It stages an explicit path list rather than everything, and ABORTS when unrelated changes are
present, so a deploy cannot sweep unrelated work into a production commit. Its live validator
distinguishes "found broken links" from "could not run the validator" per **Honest Instruments**.

## Governance

**Authority.** The universal constitution in `submodules/constitution/` is
authoritative for every topic. This document extends it with project-specific
facts and discipline. Any conflict resolves in favour of the submodule.

**Amendment procedure.** Amendments are made by running `/speckit-constitution`,
which MUST: re-measure every factual claim before restating it; record a Sync
Impact Report at the top of this file; propagate consequences to the Spec Kit
templates and runtime guidance docs; and leave no unexplained placeholder tokens.
A factual correction MUST be called out in the report rather than silently
applied.

**Versioning policy.** Semantic versioning of governance:

- **MAJOR** — a principle is removed, or redefined in a backward-incompatible way.
- **MINOR** — a principle is added, or guidance is materially expanded.
- **PATCH** — clarifications, wording, typo and factual corrections that change
  no rule.

**Push and integration.** Force-push is ABSOLUTELY forbidden (§11.4.113): no
`--force`, no `--force-with-lease`, no `+ref`, no history rewrite, with or
without approval. Integrate by fetching every remote, basing on the most-advanced
upstream tip, merging, and pushing fast-forward to every upstream. Never push to
third-party gitlinks (`submodules/superspec`) or to the constitution repository.
A push to `milosvasic.ru` deploys a live production site.

**Independent review.** Every change, including a one-line doc edit, passes an
independent review before it is accepted (§11.4.142); the model and effort are
those §11.4.209 currently names — do not restate them here, because canon has
already reversed that ordering once. A review loop MUST converge within the
round budget §11.4.276 currently names — do not restate that number here either,
for the same reason; this repository has no local gate for it yet (see
**Newly Inherited Anchors Await Local Instantiation**). A reviewer's report is
the reviewer's word: verify what it claims before acting on it.

**Compliance review.** The local gate suite is the enforcement point; there is
no server-side check. Before a release or a tag, run the full sweep plus the
verification scripts above, and record the result. An unrunnable check is
reported as such — never as a pass. Claims of compliance require the command
output that demonstrates it.

**Version**: 1.7.0 | **Ratified**: 2026-08-26 | **Last Amended**: 2026-11-29

Ratification date is DERIVED, not asserted: `git log --reverse --format=%cs --
.specify/memory/constitution.md` returns 2026-08-26, the first commit that
introduced this file. Re-derive it rather than trusting this line.



