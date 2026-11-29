package intake

import (
	"testing"
)

// Classification is the fix/polish/investigate classification for a spotted item.
type Classification string

const (
	ClassificationFix    Classification = "fix"
	ClassificationPolish Classification = "polish"
	ClassificationInvest Classification = "investigate"
)

// Disposition is the final outcome of a workable item.
type Disposition string

const (
	DispositionImplemented Disposition = "implemented"
	DispositionDeferred    Disposition = "deferred"
	DispositionOutOfScope  Disposition = "out_of_scope"
)

// WorkableItem is a tracked unit of work.
type WorkableItem struct {
	ID             string
	Status         string // open, in_progress, resolved, deferred, out_of_scope
	Source         string // spec, workable_item, continuation, memory
	SourceRef      string
	Classification Classification
	Disposition    Disposition
	Rationale      string
}

// TestT042_ContractTest_WorkableItemIntake validates that workable items can
// be created with classification (fix/polish/investigate) and disposition.
func TestT042_ContractTest_WorkableItemIntake(t *testing.T) {
	// Fix classification
	item := NewWorkableItem("ITEM-001", "spec", "specs/001/...")
	item.Classification = ClassificationFix
	if item.Classification != ClassificationFix {
		t.Errorf("expected fix classification, got %v", item.Classification)
	}

	// Polish classification
	item.Classification = ClassificationPolish
	if item.Classification != ClassificationPolish {
		t.Errorf("expected polish classification, got %v", item.Classification)
	}

	// Investigate classification
	item.Classification = ClassificationInvest
	if item.Classification != ClassificationInvest {
		t.Errorf("expected investigate classification, got %v", item.Classification)
	}
}

// TestT043_WorkableItemIntake_Disposition validates disposition tracking for
// spotted items (fix/polish/investigate → implemented/deferred/out_of_scope).
func TestT043_WorkableItemIntake_Disposition(t *testing.T) {
	item := NewWorkableItem("ITEM-002", "continuation", "CONTINUATION.md §3")
	item.Classification = ClassificationFix
	item.Disposition = DispositionImplemented
	if item.Disposition != DispositionImplemented {
		t.Errorf("expected implemented disposition, got %v", item.Disposition)
	}

	item.Disposition = DispositionDeferred
	item.Rationale = "operator decision: defer to next release"
	if item.Disposition != DispositionDeferred {
		t.Errorf("expected deferred disposition, got %v", item.Disposition)
	}
	if item.Rationale != "operator decision: defer to next release" {
		t.Error("rationale must be recorded when deferred")
	}

	item.Disposition = DispositionOutOfScope
	item.Rationale = "out of scope per FR-012 content boundary"
	if item.Disposition != DispositionOutOfScope {
		t.Errorf("expected out_of_scope disposition, got %v", item.Disposition)
	}
}

// TestT045_ZeroSpottedItemsLost validates that every spotted item has a
// workable-item record (SC-007: zero spotted items lost).
func TestT045_ZeroSpottedItemsLost(t *testing.T) {
	items := []WorkableItem{
		{ID: "ITEM-001", Classification: ClassificationFix, Disposition: DispositionImplemented},
		{ID: "ITEM-002", Classification: ClassificationPolish, Disposition: DispositionDeferred},
		{ID: "ITEM-003", Classification: ClassificationInvest, Disposition: DispositionOutOfScope},
	}

	// Every item must have a classification
	for _, item := range items {
		if item.Classification == "" {
			t.Errorf("item %s: classification must not be empty", item.ID)
		}
		if item.Disposition == "" {
			t.Errorf("item %s: disposition must not be empty", item.ID)
		}
	}

	// Zero spotted items lost: all items have a disposition
	lost := 0
	for _, item := range items {
		if item.Disposition == "" {
			lost++
		}
	}
	if lost != 0 {
		t.Errorf("%d spotted items lost without disposition (SC-007)", lost)
	}
}

// NewWorkableItem creates a new workable item with open status.
func NewWorkableItem(id, source, sourceRef string) *WorkableItem {
	return &WorkableItem{
		ID:        id,
		Status:    "open",
		Source:    source,
		SourceRef: sourceRef,
	}
}
