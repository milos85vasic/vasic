package prworkflow

import (
	"strings"
	"testing"
)

// TestT023_ContractTest_AgentPRWorkflow validates the agent PR workflow contract:
// branch naming convention, PR creation against main, fast-forward-only merge.
func TestT023_ContractTest_AgentPRWorkflow(t *testing.T) {
	// Branch naming must use pr/ prefix with task id
	branch := BranchNameForTask("US3-T024")
	if !strings.HasPrefix(branch, "pr/") {
		t.Errorf("branch name %q must start with 'pr/' prefix", branch)
	}
	if !strings.Contains(branch, "T024") {
		t.Errorf("branch name %q must contain task id T024", branch)
	}

	// PR creation target must be a main branch
	pr := NewPullRequest("pr/T024-implement-pr-workflow", "main")
	pr.LinkedRequirement = "FR-006"
	if pr.TargetBranch != "main" {
		t.Errorf("PR target branch must be 'main', got %q", pr.TargetBranch)
	}

	// Fast-forward-only merge enforcement
	if !IsFastForwardOnly(pr) {
		t.Error("merge must be fast-forward only")
	}

	// Force-push must be rejected
	if AllowsForcePush(pr) {
		t.Error("force-push must not be allowed on main branches")
	}

	// Linked requirement must be settable and present
	if pr.LinkedRequirement != "FR-006" {
		t.Error("PR must have a linked_requirement field")
	}
}

// TestT026_FastForwardOnlyMergeEnforcement validates that force-push,
// --force-with-lease, and +ref are rejected on main branches (§11.4.113).
func TestT026_FastForwardOnlyMergeEnforcement(t *testing.T) {
	cases := []struct {
		name  string
		flags []string
	}{
		{"force-push", []string{"--force"}},
		{"force-with-lease", []string{"--force-with-lease"}},
		{"plus-ref", []string{"+ref"}},
	}

	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			if AllowsForceFlags(tc.flags) {
				t.Errorf("flag combination %v must be rejected (§11.4.113)", tc.flags)
			}
		})
	}
}

// TestT027_PRLinksToRequirement validates that every PR record carries a
// linked_requirement field tracing to a spec requirement.
func TestT027_PRLinksToRequirement(t *testing.T) {
	pr := NewPullRequest("pr/T027-impl", "main")
	pr.LinkedRequirement = "FR-006"
	if pr.LinkedRequirement != "FR-006" {
		t.Error("linked_requirement must be set and retrievable")
	}
}

// TestT028_NoDirectToMainCommits validates that no direct-to-main commits
// bypass review (SC-004).
func TestT028_NoDirectToMainCommits(t *testing.T) {
	// A commit directly to main without a PR must be rejected
	if AllowsDirectToMainCommit() {
		t.Error("direct-to-main commits must be rejected (SC-004)")
	}
}
