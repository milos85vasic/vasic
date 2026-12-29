# Second prompt audit: source of the registered gaps, slice 1 (process and constitution)

| Field | Value |
|---|---|
| Revision | 2 |
| Created | 2026-12-29 |
| Status of this document | Record of what was measured. It proves no closure. |

The audit files are kept outside this repository. Ids `SH-` resolve only there. Every reading below was taken on 2026-12-29 in a
fresh umbrella clone with its 27 submodules, or live. "Reported" means it was taken from the named source and not run again.

| Item | Source | Basis |
|---|---|---|
| VSC-568 | PR 250 | merge measured; the follow-ups are reported by its review |
| VSC-569 | canon 11.4.302(E), SH-15 | measured: `verify_unmerged_have_prs.sh --gh milos85vasic/vasic` exits 1, no-pr=7, merged 238; closed PRs 26 and 185 read; the operator answer of 2026-12-25 is reported by the review of PR 251 |
| VSC-570 | canon 11.4.301 | measured: `cm_payg_default_cheap_tier.sh` exits 1, VIOLATIONS 32, UNCLASSIFIED 5 |
| VSC-571 | cascade C2, C8 | measured: `verify-governance-cascade.sh` exits 1, 10 PASS, 2 FAIL |
| VSC-572, VSC-573 | review of PR 249 | carrier text read; the surviving mutants are reported |
| VSC-574 | brief | measured: exit 2, "awk: Argument list too long" |
| VSC-575, VSC-432 | SH-20, review of PR 251 | measured on 81f3d0b1: `scripts/audit/zero_findings_sweep.sh` exits 1, TOTAL live=8, ceiling=7 |
| VSC-576 | SH-19 | measured: process list |
| VSC-400 | SH-18 | measured: output below; seven `known_marketplaces.json` files read |
| VSC-468, CON-002, VSC-524 | SH-04, SH-05 | measured: `git ls-remote` and GitHub compare |
| VSC-404, VSC-424, VSC-481 | SH-28, SH-14, SH-22 | measured: provider setting, branch list, `df` |
| VSC-464, VSC-473, VSC-523, VSC-565 | SH-21, SH-26, SH-11, brief | reported; the log length of VSC-473 is from the audit |
| VSC-510, VSC-564, VSC-566 | operator, 2026-12-29 | [decision record](../governance/OPERATOR-DECISION-TRANSLATION-AI-REVIEW-2026-12-29.md) |

## VSC-400: the plugin does not load

    $ claude plugin list
      helix@helix-constitution
        Version: 1.0.0
        Scope: user
        Status: failed to load
        Error: Marketplace helix-constitution failed to load: cache-miss

## Not registered

- SH-02 and SH-08 (credential files on this host): reported to the conductor, not described in this public repository.
- SH-06, SH-07, SH-09, SH-10, SH-13, SH-16, SH-24, SH-27, SH-29 and the site entries `MS-` follow in slice 2.
- Already covered, no change: SH-01 (VSC-541), SH-03 (VSC-544), SH-12 (VSC-515), SH-17 (VSC-547, VSC-548),
  SH-23 (VSC-514), SH-25 (VSC-403). The five lagging nested constitution pins are VSC-448; the worktree hook is VSC-567.
