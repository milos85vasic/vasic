package wi

import (
	"os"
	"path/filepath"
	"testing"
)

// TestScanSpecDirs_FindsAllSpecDirs is T010: contract test for the spec
// directory scanner. It must FAIL before T013/T014 implement ScanSpecDirs.
//
// The scanner walks `specs/` at the repo root and each sub-project's
// `specs/` directory, returning every spec directory with its implementation
// status. Zero specs may be unaccounted for (SC-001).
func TestScanSpecDirs_FindsAllSpecDirs(t *testing.T) {
	root := t.TempDir()
	// Umbrella specs tree.
	if err := os.MkdirAll(filepath.Join(root, "specs", "001-foo"), 0o755); err != nil {
		t.Fatal(err)
	}
	if err := os.MkdirAll(filepath.Join(root, "specs", "028-bar"), 0o755); err != nil {
		t.Fatal(err)
	}
	// Sub-project specs tree.
	if err := os.MkdirAll(filepath.Join(root, "job_seeker", "specs", "001-job-seeker-mvp"), 0o755); err != nil {
		t.Fatal(err)
	}
	if err := os.MkdirAll(filepath.Join(root, "milosvasic.ru", "specs"), 0o755); err != nil {
		t.Fatal(err)
	}

	dirs, err := ScanSpecDirs(root)
	if err != nil {
		t.Fatalf("ScanSpecDirs should exist and return no error on a valid tree: %v", err)
	}

	// Expect exactly the three real spec dirs plus the empty milosvasic.ru specs
	// parent (which carries no numbered spec but is a declared specs root).
	want := map[string]bool{
		filepath.Join(root, "specs", "001-foo"):                          true,
		filepath.Join(root, "specs", "028-bar"):                          true,
		filepath.Join(root, "job_seeker", "specs", "001-job-seeker-mvp"): true,
	}
	if len(dirs) != len(want) {
		t.Fatalf("ScanSpecDirs returned %d dirs, want %d: %v", len(dirs), len(want), dirs)
	}
	for _, d := range dirs {
		if !want[d] {
			t.Errorf("unexpected spec dir returned: %s", d)
		}
	}
}

// TestScanSpecDirs_EmptyTree_ReturnsNone confirms the scanner returns an empty
// slice (not an error) when no specs exist, so callers can distinguish "none"
// from "could not determine".
func TestScanSpecDirs_EmptyTree_ReturnsNone(t *testing.T) {
	root := t.TempDir()
	dirs, err := ScanSpecDirs(root)
	if err != nil {
		t.Fatalf("ScanSpecDirs on an empty tree should return no error: %v", err)
	}
	if len(dirs) != 0 {
		t.Fatalf("ScanSpecDirs on empty tree returned %d dirs, want 0: %v", len(dirs), dirs)
	}
}

// TestReadWorkableItemsDB_ReadsAllItems is T011: contract test for the
// workable-items DB reader. It must FAIL before T015 implements
// ReadWorkableItemsDB.
//
// The reader queries the canonical `items` table and returns every workable
// item with its id, status, source, classification, and disposition. It must
// never collapse a missing/unreadable database into a success; it reports the
// error so the caller can return state 2 (could-not-determine) per Honest
// Instruments.
func TestReadWorkableItemsDB_ReadsAllItems(t *testing.T) {
	db := newDB(t)
	if _, err := db.Exec(`INSERT INTO items (atm_id, type, status, severity, title, description, current_location, created_by) VALUES ('VSC-001','Feature','open','','adopt tracker','adopt the tracker','Issues','operator')`); err != nil {
		t.Fatal(err)
	}
	if _, err := db.Exec(`INSERT INTO items (atm_id, type, status, severity, title, description, current_location, created_by) VALUES ('WSP-002','Task','resolved','','sync docs','sync the docs','Fixed','operator')`); err != nil {
		t.Fatal(err)
	}

	items, err := ReadWorkableItemsDB(db)
	if err != nil {
		t.Fatalf("ReadWorkableItemsDB should exist and return no error on a valid DB: %v", err)
	}
	if len(items) != 2 {
		t.Fatalf("ReadWorkableItemsDB returned %d items, want 2: %v", len(items), items)
	}
	ids := map[string]bool{}
	for _, it := range items {
		ids[it.ID] = true
	}
	if !ids["VSC-001"] || !ids["WSP-002"] {
		t.Errorf("ReadWorkableItemsDB did not return both inserted items: %v", ids)
	}
}

// TestReadWorkableItemsDB_NilDB_ReturnsError confirms the reader reports an
// error for a nil DB rather than silently returning empty (Honest Instruments:
// state 2 is never collapsed into state 0).
func TestReadWorkableItemsDB_NilDB_ReturnsError(t *testing.T) {
	_, err := ReadWorkableItemsDB(nil)
	if err == nil {
		t.Fatal("ReadWorkableItemsDB(nil) should return an error, not nil")
	}
}

// TestClassifyItem_ClassifiedWithRationale is T012: contract test for the
// item classification logic. It must FAIL before T008 implements ClassifyItem.
//
// Classification returns one of implemented / partially_implemented /
// not_implemented, each with a non-empty rationale. Every inventory item must
// carry a final disposition (FR-015).
func TestClassifyItem_ClassifiedWithRationale(t *testing.T) {
	cases := []struct {
		name   string
		status string // "open" | "in_progress" | "resolved" | "deferred" | "out_of_scope"
		want   string // "not_implemented" | "partially_implemented" | "implemented"
	}{
		{"open item", "open", "not_implemented"},
		{"in-progress item", "in_progress", "partially_implemented"},
		{"resolved item", "resolved", "implemented"},
	}
	for _, c := range cases {
		t.Run(c.name, func(t *testing.T) {
			got, rationale, err := ClassifyItem(c.status)
			if err != nil {
				t.Fatalf("ClassifyItem(%q) returned unexpected error: %v", c.status, err)
			}
			if got != c.want {
				t.Errorf("ClassifyItem(%q) = %q, want %q", c.status, got, c.want)
			}
			if rationale == "" {
				t.Errorf("ClassifyItem(%q) returned empty rationale", c.status)
			}
		})
	}
}

// TestClassifyItem_UnknownStatus_ReturnsError confirms classification refuses
// an unknown status rather than guessing (Evidence-Based Claims: no bluffing).
func TestClassifyItem_UnknownStatus_ReturnsError(t *testing.T) {
	_, _, err := ClassifyItem("not-a-real-status")
	if err == nil {
		t.Fatal("ClassifyItem(unknown status) should return an error, not nil")
	}
}
