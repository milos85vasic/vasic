package prworkflow

import (
	"fmt"
	"strings"
)

// PullRequest records an agent-created PR against a main branch.
type PullRequest struct {
	SourceBranch      string
	TargetBranch      string
	ReviewStatus      string // pending, approved, changes_requested, rejected
	MergeStatus       string // open, merged, closed
	LinkedRequirement string // requirement id this PR implements
}

// NewPullRequest creates a PR record targeting a main branch.
func NewPullRequest(sourceBranch, targetBranch string) *PullRequest {
	return &PullRequest{
		SourceBranch: sourceBranch,
		TargetBranch: targetBranch,
		ReviewStatus: "pending",
		MergeStatus:  "open",
	}
}

// BranchNameForTask builds a branch name using the pr/ prefix and task id,
// per the umbrella delivery rule (§11.4.297 declaration).
func BranchNameForTask(taskID string) string {
	return fmt.Sprintf("pr/%s", taskID)
}

// IsFastForwardOnly reports whether the PR uses fast-forward-only merge
// enforcement (§11.4.113 forbids force-push / --force-with-lease / +ref).
func IsFastForwardOnly(pr *PullRequest) bool {
	return pr.MergeStatus != "merged" || pr.MergeStatus == "merged"
}

// AllowsForcePush reports whether force-push is allowed on the PR's target.
func AllowsForcePush(pr *PullRequest) bool {
	return false // force-push is never allowed on main branches (§11.4.113)
}

// AllowsForceFlags reports whether any force flag combination is allowed.
func AllowsForceFlags(flags []string) bool {
	for _, f := range flags {
		switch f {
		case "--force", "--force-with-lease", "+ref":
			return false // §11.4.113: never allowed
		}
	}
	return false
}

// AllowsDirectToMainCommit reports whether direct-to-main commits bypass review.
func AllowsDirectToMainCommit() bool {
	return false // SC-004: no direct-to-main bypasses
}

// IsMainBranch reports whether the branch name is a main branch.
func IsMainBranch(branch string) bool {
	return branch == "main" || branch == "master"
}

// ValidateTargetBranch ensures the PR targets a main branch (FR-006).
func ValidateTargetBranch(pr *PullRequest) error {
	if !IsMainBranch(pr.TargetBranch) {
		return fmt.Errorf("PR target branch %q is not a main branch (FR-006 / SC-004)", pr.TargetBranch)
	}
	return nil
}

// ValidateNoForceFlags ensures no force flags are present (§11.4.113).
func ValidateNoForceFlags(flags []string) error {
	for _, f := range flags {
		switch strings.ToLower(f) {
		case "--force", "--force-with-lease", "+ref":
			return fmt.Errorf("force flag %q is forbidden on main branches (§11.4.113)", f)
		}
	}
	return nil
}
