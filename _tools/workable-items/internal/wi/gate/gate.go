package gate

// GateResultState is a three-valued gate result: 0=pass, 1=fail, 2=could-not-determine.
type GateResultState int

const (
	StatePass  GateResultState = 0 // pass
	StateFail  GateResultState = 1 // fail
	StateUndet GateResultState = 2 // could-not-determine (never collapsed into pass)
)

// GateResult records a single gate execution result with machine-produced evidence.
type GateResult struct {
	GateID    string
	State     GateResultState
	OutputRef string // path to command output / logs / test report
	Evidence  string // machine-produced evidence summary
	Collapsed bool   // true if state 2 was collapsed into 0 or 1 (forbidden by SC-005)
}

// ValidateState reports whether the gate state is a valid three-valued state (0/1/2).
func ValidateState(s GateResultState) bool {
	return s == StatePass || s == StateFail || s == StateUndet
}

// IsCollapsed reports whether state 2 was illegally collapsed into pass or fail.
func IsCollapsed(r GateResult) bool {
	return r.State == StateUndet && r.Collapsed
}

// AllGatesValid checks that every result in the slice uses a valid state and
// no state-2 result is collapsed into pass (SC-005).
func AllGatesValid(results []GateResult) bool {
	for _, r := range results {
		if !ValidateState(r.State) {
			return false
		}
		if r.State == StateUndet && r.Collapsed {
			return false
		}
	}
	return true
}
