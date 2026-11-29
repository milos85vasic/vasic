# Interface Contracts — complete-all-remaining-work

**Decision**: No external contracts defined for this feature.

**Rationale**: This feature is internal governance/tooling — an operational procedure for inventorying work, executing remaining work via agent PRs, and synchronizing workable items. It exposes no public API, CLI schema, web endpoint, parser grammar, or UI contract to users or other systems. It reuses existing interfaces:
- `scripts/pre-push-gates.sh` (existing gate suite)
- `_tools/workable-items` (existing Go binary, three-valued exit codes)
- `docs/workable_items.db` (existing SQLite schema)

Per Phase 1 rules, contracts are skipped for purely internal tooling.

**Internal schemas documented elsewhere**: `data-model.md` (Workable Item, Spec Inventory Entry, Pull Request Record, Verification Evidence, Forge Issue Mirror, Docs Chain Sync Record).
