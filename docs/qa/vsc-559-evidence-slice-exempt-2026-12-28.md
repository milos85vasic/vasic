# VSC-559 closure: the slice check applies the evidence-only exemption

| Field | Value |
|---|---|
| Revision | 1 |
| Date | 2026-12-28 |
| Item | VSC-559, Roadmap item VSC-436 |
| Decision | [`OPERATOR-DECISION-EVIDENCE-SLICES-2026-12-27.md`](../governance/OPERATOR-DECISION-EVIDENCE-SLICES-2026-12-27.md) |
| Merged | PR 241, merge commit `b6afb7ce79e1`; independent review GO in round 2 |

## Requirement check on main

Requirement JS-081 of the requirements audit, "The umbrella slice check applies the evidence-only exemption", was run on umbrella main
`c323002b3fd6` on 2026-12-28 at 07:05:44 UTC:

```
req_id JS-081  result PASS  rc 0
MUTATION PROOF: 95 cases, 95 passed, 0 failed
```

The full output is in the audit bundle `20261228T070544Z`, kept outside the repository (sha256 of its stdout: `4c07f53ac509`).

## Real evidence

The files of job_seeker PR 494 (1629 lines, evidence only) were replayed on local commits:

| Checker | Data at BASE | Result |
|---|---|---|
| before PR 241 | with `filenames: [SHA256SUMS]` | rc 1 |
| after PR 241 | without `filenames` | rc 1 |
| after PR 241 | with `filenames` (job_seeker PR 517) | rc 0 |

## Follow-ups

- More proof cases (review note R1) and the wording notes (R2, R3) land together with this record.
- Speed on large ranges and the line-based reading of the data are VSC-565.
