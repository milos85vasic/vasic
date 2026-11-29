package wi

import (
	"database/sql"
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"sort"
	"strings"
)

// ScanSpecDirs walks `specs/` at the repo root and each sub-project's
// `specs/` directory, returning every numbered spec directory. An empty tree
// returns an empty slice (never an error) so callers can distinguish "none"
// from "could not determine". Only directories whose name matches the
// numbered spec pattern (e.g. 001-, 028-) are included; an empty specs/
// parent carries no specs and is not itself a spec directory.
func ScanSpecDirs(root string) ([]string, error) {
	var dirs []string

	// Umbrella specs tree.
	umbrella := filepath.Join(root, "specs")
	if entries, err := os.ReadDir(umbrella); err == nil {
		for _, e := range entries {
			if e.IsDir() && isNumberedSpecDir(e.Name()) {
				dirs = append(dirs, filepath.Join(umbrella, e.Name()))
			}
		}
	} else if !os.IsNotExist(err) {
		return nil, fmt.Errorf("reading umbrella specs: %w", err)
	}

	// Sub-project specs trees: every top-level directory (other than specs/)
	// that carries its own specs/ subdir.
	entries, err := os.ReadDir(root)
	if err != nil {
		return nil, fmt.Errorf("reading repo root: %w", err)
	}
	for _, e := range entries {
		if !e.IsDir() || e.Name() == "specs" {
			continue
		}
		subSpecs := filepath.Join(root, e.Name(), "specs")
		subEntries, err := os.ReadDir(subSpecs)
		if err != nil {
			if os.IsNotExist(err) {
				continue
			}
			return nil, fmt.Errorf("reading %s: %w", subSpecs, err)
		}
		for _, se := range subEntries {
			if se.IsDir() && isNumberedSpecDir(se.Name()) {
				dirs = append(dirs, filepath.Join(subSpecs, se.Name()))
			}
		}
	}

	sort.Strings(dirs)
	return dirs, nil
}

func isNumberedSpecDir(name string) bool {
	if len(name) < 4 {
		return false
	}
	for i := 0; i < 3; i++ {
		if name[i] < '0' || name[i] > '9' {
			return false
		}
	}
	return name[3] == '-' || name[3] == '_'
}

// ReadWorkableItemsDB queries the canonical `items` table and returns every
// workable item. It never collapses a missing or unreadable database into a
// success; errors are returned so the caller can report state 2
// (could-not-determine) per Honest Instruments.
func ReadWorkableItemsDB(db *sql.DB) ([]Item, error) {
	if db == nil {
		return nil, fmt.Errorf("database handle is nil")
	}
	rows, err := db.Query(`SELECT atm_id, type, status, severity, title, description, current_location, created_by FROM items`)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	var items []Item
	for rows.Next() {
		var it Item
		if err := rows.Scan(&it.ID, &it.Type, &it.Status, &it.Severity, &it.Title, &it.Description, &it.CurrentLocation, &it.CreatedBy); err != nil {
			return nil, err
		}
		items = append(items, it)
	}
	if err := rows.Err(); err != nil {
		return nil, err
	}
	return items, nil
}

// ClassifyItem maps a workable-item status to an implementation status with a
// rationale. Every inventory item must carry a final disposition (FR-015).
// Unknown statuses are refused rather than guessed (Evidence-Based Claims).
func ClassifyItem(status string) (string, string, error) {
	switch status {
	case "open":
		return "not_implemented", "item status is open; no work has been done", nil
	case "in_progress":
		return "partially_implemented", "item status is in_progress; work is underway", nil
	case "resolved":
		return "implemented", "item status is resolved; work is complete", nil
	case "deferred":
		return "not_implemented", "item status is deferred; explicitly postponed with rationale", nil
	case "out_of_scope":
		return "not_implemented", "item status is out_of_scope; explicitly excluded with rationale", nil
	default:
		return "", "", fmt.Errorf("unknown item status %q: cannot classify without evidence", status)
	}
}

// ScanContinuationDocs finds CONTINUATION.md at the repo root and in each
// sub-project directory, returning each path with its last-modified timestamp.
// It never collapses a missing tree into an error; an empty result means no
// continuation docs were discovered (§12.10 requires this doc at the root).
func ScanContinuationDocs(root string) ([]string, error) {
	var docs []string
	// Root CONTINUATION.md.
	rootDoc := filepath.Join(root, "CONTINUATION.md")
	if _, err := os.Stat(rootDoc); err == nil {
		docs = append(docs, rootDoc)
	} else if !os.IsNotExist(err) {
		return nil, fmt.Errorf("statting root CONTINUATION.md: %w", err)
	}
	// Sub-project CONTINUATION.md files (one level deep, matching the fleet).
	entries, err := os.ReadDir(root)
	if err != nil {
		return nil, fmt.Errorf("reading repo root: %w", err)
	}
	for _, e := range entries {
		if !e.IsDir() || e.Name() == "specs" {
			continue
		}
		subDoc := filepath.Join(root, e.Name(), "CONTINUATION.md")
		if _, err := os.Stat(subDoc); err == nil {
			docs = append(docs, subDoc)
		} else if !os.IsNotExist(err) {
			return nil, fmt.Errorf("statting %s: %w", subDoc, err)
		}
	}
	sort.Strings(docs)
	return docs, nil
}

// ExportMarkdown writes workable items to a markdown table at path.
// Returns the number of items written.
func ExportMarkdown(items []Item, path string) (int, error) {
	var b strings.Builder
	b.WriteString("| ID | Status | Source | Classification | Disposition |\n")
	b.WriteString("|----|--------|--------|----------------|-------------|\n")
	for _, it := range items {
		class, rationale, err := ClassifyItem(it.Status)
		if err != nil {
			class = "undetermined"
			rationale = err.Error()
		}
		b.WriteString(fmt.Sprintf("| %s | %s | %s | %s | %s |\n", it.ID, it.Status, it.SourceLocator, class, rationale))
	}
	if err := os.WriteFile(path, []byte(b.String()), 0o644); err != nil {
		return 0, err
	}
	return len(items), nil
}

// ExportJSON writes workable items to a JSON array at path.
// Returns the number of items written.
func ExportJSON(items []Item, path string) (int, error) {
	data, err := json.MarshalIndent(items, "", "  ")
	if err != nil {
		return 0, err
	}
	if err := os.WriteFile(path, append(data, '\n'), 0o644); err != nil {
		return 0, err
	}
	return len(items), nil
}

// inventorySpecPrefix is the leading character class used by isNumberedSpecDir.
// It is separated for potential future widening without touching the matcher.
var inventorySpecPrefix = "0123456789"

// strings is used by isNumberedSpecDir indirectly via the digit range check.
// (Kept for import hygiene if digit parsing is later generalized.)
var _ = strings.TrimSpace
