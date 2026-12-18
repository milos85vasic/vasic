# Operator decision: one-time milosvasic.ru deploy (Q30), a knowing deviation from 11.4.298

| Field | Value |
|---|---|
| Revision | 2 (review finding on section 4 corrected before merge) |
| Recorded | 2026-12-01 |
| Decision date | 2026-12-01 (operator asked directly in session; turn identifier UNCONFIRMED) |
| Canon | `submodules/constitution/Constitution.md` §11.4.298 |
| Status | **Knowing deviation, not compliance. Not an `Override §X.Y`. The site remains untagged.** |
| Scope | one deploy of `milos85vasic/milosvasic.ru`, nothing else with it |

## Contents

1. [The decision](#1-the-decision)
2. [What was deployed](#2-what-was-deployed)
3. [Evidence](#3-evidence)
4. [Deploy key](#4-deploy-key)
5. [Not run, and what stays open](#5-not-run-and-what-stays-open)

## 1. The decision

The operator authorized one exception to the hold on merges to the site's `main`: deploy the removal of the two
leftover public files now. The exact condition, verbatim (spelling preserved):

> "Do 1 however milosvasic.ru is PERSONAL WEBSITE so it is critical to have all data about Milos Vasic, CV,
> Portofloio, everything there is! milosvasic.ru is not generic reusable platform, however Job Seeker is a Service /
> Solution for wide selling and deployment to various clients !!!"

No live run on connected target hardware exists for this build, so §11.4.298 was **not** met. The product state is
not `RELEASABLE`, no tag was made, and the hold applies again to every later merge. This record authorizes nothing
further.

## 2. What was deployed

- Pull request `milos85vasic/milosvasic.ru#12`, reviewed head `f4eae6a33ea8`, merge commit `cee36bd499c0`, merged
  2026-12-01T18:21:09Z. Previous production commit: `9b2e7287ad4e`.
- Change: `_config.yml` only (exclude `pages/Cover_Letter.md`; `sass: sourcemap: never`). `pages.yml` unchanged.
- Pages run `46713715842`: success.
- `cee36bd499c0` was read back with `git ls-remote` on the deploying repository, on its old name
  `milos85vasic/milosvasic.net.v2` (the provider resolves it to the same repository, id 439095641) and on the
  GitFlic mirror.

**The Markdown source was not deleted. It stays readable in the public site repository and in its git history.**
This change stops serving it from the website only. The source map is a build output; the style sheet source it
describes is also in the public repository.

## 3. Evidence

The author's evidence. Before the merge an independent read-only reviewer gave GO (no blocking findings) on head
`f4eae6a33ea8`; it recomputed the two build manifests and their differences against the production artifact. It did
not check the spec or preflight rows below.

| Check | Result |
|---|---|
| Live before (2026-12-01T15:34:56Z and 18:21:05Z) | both URLs 200 |
| Container build of `9b2e728` (`site-build -workload jekyll -build-year 2026`) vs the provider's Pages artifact then in production | 1004/1004 files identical |
| Branch build vs that baseline | 1002 files; the two files absent; `assets/css/style.css` lost only its trailing `/*# sourceMappingURL=style.css.map */` (37 bytes); nothing else differs |
| Unpublished-files spec, locally extended with the two paths, chromium | baseline: 2 failed (the two new paths), 7 passed; branch: 9 passed |
| Suite preflight on both builds | rc 0 |
| Live after, 18:22:03Z | both URLs 404 |
| Live parity, first pass | 1001 equal; one request answered 503, then 200 with equal bytes three times |
| Live parity, second full pass (18:22:43Z to 18:22:55Z) | **1002/1002 equal** to the branch build, including all 48 PDFs (15 cover letter PDFs and 17 files with `_CV` in the name among them) |
| `digital.vasic.dev` (the `vasic.digital` site), same two paths | 404; its saved Pages artifact of `3d7ccb3` holds no `.map` file and no cover letter file other than PDFs. Not changed |

Parity is a reading at one time from one CDN edge, of response bodies only.

## 4. Deploy key

Deleted 2026-12-01T18:23:27Z: read-only deploy key id `171079854` on `vasic-digital/milosvasic_ru_private`
(HTTP 204; the key list is then empty). Evidence read before deletion:

- Provider `last_used`: 2026-11-25T11:04:11Z. Limit: runs up to 2026-11-25T11:22Z also used the key, so this field
  is not exact to the minute. It shows no use on a later day.
- Known consumers, both ended: (a) a checkout step in `pages.yml`, removed in site commit `fb1ca3c`; every Pages run
  on `main` from that commit on ran without it, including run `46713715842` above; (b) the temporary workflow
  `private-vault-proof.yml` on two proof branches (runs `45600890856` and `45602267441`, 2026-11-25), removed in
  `f82c93f`. No branch of the site repository listed on the provider carries that file now.
- The old step is still in the stale branch `pr/pin-setup-ruby`. Its workflow starts only on a push to `main` or by
  manual dispatch, and the secret's environment admits only `main`.
- GitHub code search over the two owners found the secret name only in two umbrella documents. None of the three
  public key files in the working host's `~/.ssh` matches.
- UNKNOWN: whether any copy of the private half exists elsewhere. With the key deleted, a copy opens nothing.

Not touched: the Actions secret `PRIVATE_VAULT_DEPLOY_KEY` (now without effect), the `private-vault` environment and
its reference in `pages.yml`. Removing them is a separate operator decision.
[`MILOSVASIC-RU-PRIVATE-VAULT-2026-11-25.md`](MILOSVASIC-RU-PRIVATE-VAULT-2026-11-25.md) describes the key as
present; this record supersedes that statement.

## 5. Not run, and what stays open

- The full local Playwright suite did **not** run: it waited for an admission slot and was stopped unadmitted when
  the session had to wrap up. Firefox and webkit did not run. The post-deploy live Playwright specs did not run.
- The reviewer ran no tests and did not rebuild.
- The two new paths are **not yet** in the tracked spec `_tests/tests/milosvasic-ru-unpublished-files.spec.js`. The
  umbrella's `milosvasic.ru` gitlink was not moved by this change, so adding them is owed together with that pin bump.
- The site stays untagged and `RELEASABLE` is not claimed.
