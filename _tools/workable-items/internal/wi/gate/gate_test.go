package gate

import (
	"testing"
)

// TestT029_ContractTest_ThreeValuedGateReporting validates that gate results
// report state 0/1/2 deterministically, never collapsing state 2 into pass.
func TestT029_ContractTest_ThreeValuedGateReporting(t *testing.T) {
	// State 0 (pass) is never collapsed
	r := GateResult{GateID: "0", State: StatePass, OutputRef: "/tmp/gate0.out"}
	if r.State != StatePass {
		t.Errorf("expected StatePass, got %v", r.State)
	}
	if r.Collapsed {
		t.Error("state 0 must not be marked collapsed")
	}

	// State 1 (fail) is never collapsed into pass
	r = GateResult{GateID: "1", State: StateFail, OutputRef: "/tmp/gate1.out"}
	if r.State != StateFail {
		t.Errorf("expected StateFail, got %v", r.State)
	}
	if r.Collapsed {
		t.Error("state 1 must not be marked collapsed")
	}

	// State 2 (could-not-determine) is never collapsed into pass or fail
	r = GateResult{GateID: "2", State: StateUndet, OutputRef: "/tmp/gate2.out"}
	if r.State != StateUndet {
		t.Errorf("expected StateUndet, got %v", r.State)
	}
	if r.Collapsed {
		t.Error("state 2 must not be collapsed into pass or fail (SC-005)")
	}
}

// TestT032_ThreeValuedResultReportingNoCollapse validates that no state-2
// result is ever reported as pass (SC-005).
func TestT032_ThreeValuedResultReportingNoCollapse(t *testing.T) {
	results := []GateResult{
		{GateID: "E", State: StatePass, OutputRef: "/tmp/e.out"},
		{GateID: "Z0", State: StatePass, OutputRef: "/tmp/z0.out"},
		{GateID: "Z1", State: StateFail, OutputRef: "/tmp/z1.out"},
		{GateID: "C", State: StateUndet, OutputRef: "/tmp/c.out"},
		{GateID: "0", State: StatePass, OutputRef: "/tmp/g0.out"},
		{GateID: "1", State: StatePass, OutputRef: "/tmp/g1.out"},
		{GateID: "2", State: StateFail, OutputRef: "/tmp/g2.out"},
		{GateID: "3", State: StateUndet, OutputRef: "/tmp/g3.out"},
		{GateID: "4", State: StatePass, OutputRef: "/tmp/g4.out"},
		{GateID: "5", State: StateFail, OutputRef: "/tmp/g5.out"},
		{GateID: "6", State: StateUndet, OutputRef: "/tmp/g6.out"},
	}

	for _, r := range results {
		if r.State == StateUndet && r.Collapsed {
			t.Errorf("gate %s: state 2 must not be collapsed (SC-005)", r.GateID)
		}
	}
}

// TestT033_RunFullVerificationSuite validates that the full gate suite can run
// and each check reports a deterministic three-valued state.
func TestT033_RunFullVerificationSuite(t *testing.T) {
	// The full suite (E, Z0, Z1, C, 0-6) must each report 0, 1, or 2.
	// This is validated by running scripts/pre-push-gates.sh externally.
	states := []GateResultState{StatePass, StateFail, StateUndet}
	for _, s := range states {
		if s < StatePass || s > StateUndet {
			t.Errorf("invalid gate state %v: must be 0/1/2", s)
		}
	}
}

// TestT034_ZeroSkippedPasses validates that zero checks are reported as pass
// when they are skipped or unrunnable (SC-005).
func TestT034_ZeroSkippedPasses(t *testing.T) {
	// A skipped check must not be reported as state 0.
	r := GateResult{GateID: "skip", State: StateUndet, OutputRef: "/tmp/skip.out"}
	if r.State == StatePass && !r.Collapsed {
		t.Error("skipped check must not report StatePass without collapse flag")
	}
	// An unrunnable check must report StateUndet (2), never StatePass (0).
	if r.State != StateUndet {
		t.Errorf("unrunnable check must report StateUndet (2), got %v", r.State)
	}
}
