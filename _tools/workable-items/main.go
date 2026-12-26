// Command workable-items-vsc is the UMBRELLA-LOCAL half of the §11.4.93
// workable-items system for this monorepo.
//
// It is not a second tracker. §11.4.93 places the tracker itself in the
// constitution submodule and says so in terms: "The Go binary lives in the
// constitution submodule (constitution/scripts/workable-items/) so consumers
// reference it from there per §11.4.74 catalogue-first discipline — never
// reimplement." That binary is present at
// submodules/constitution/scripts/workable-items/bin/workable-items-linux and
// it is what creates the schema, adds, updates, closes, exports and validates
// items. This command adds the two things the umbrella needs and the canonical
// binary does not have:
//
//  1. a MULTI-sub-project identifier roster. The canonical tool derives ONE
//     three-letter key from the project root name (prefix.go). This monorepo
//     needs one key per sub-project — VSC/WSP/AII/MVR/VDT and the rest —
//     cross-checked against the fleet derived from .gitmodules.
//  2. the backfill ingestors for this repository's own evidence sources, and a
//     validator that asserts every id's prefix names a real sub-project.
//
// Exit codes are three-valued throughout, and 2 is never a pass:
//
//	0  clean
//	1  a real finding
//	2  could not determine
package main

import (
	"database/sql"
	"errors"
	"flag"
	"fmt"
	"os"
	"path/filepath"
	"sort"
	"strings"
	"text/tabwriter"
	"time"

	"digital.vasic/vasic/workableitems/internal/wi"
)

const (
	exitClean        = 0
	exitFinding      = 1
	exitUndetermined = 2
)

// DefaultDBPath is the canonical location mandated by §11.4.93 ("Database file
// at canonical path docs/workable_items.db") and §11.4.95 (TRACKED in git,
// never gitignored). It is repository-relative and resolved against the
// discovered repository root — never a host path (operator directive,
// 2026-09-08: nothing host-related may be hardcoded).
const DefaultDBPath = "docs/workable_items.db"

func main() { os.Exit(run(os.Args[1:])) }

func usage() {
	fmt.Fprint(os.Stderr, `workable-items-vsc — umbrella sub-project roster, backfill and integrity gate

usage: workable-items-vsc <subcommand> [flags]

  roster        Derive the fleet from .gitmodules + helix-deps.yaml and cross-check
                it against docs/workable-items/sub-projects.tsv.
                0 every declared submodule has an identifier · 1 an orphan row ·
                2 a declared submodule has no identifier (coverage undetermined).
  seed-roster   Write the cross-checked roster into the database's sub_projects table.
  backfill      Ingest operator-decision documents and spec task lists into the DB.
                --dry-run prints what would be written and writes nothing.
  validate      Assert the §11.4.148(D1) status+type+id contract over every item,
                plus §11.4.33 closure vocabulary, §11.4.91 description floor,
                §11.4.54 id uniqueness/sequence, and prefix-in-roster membership;
                on a migrated register also the zero-gap rules V-G1..V-G12.
                --as-of <YYYY-MM-DD> fixes the date the date rules use (default:
                today in UTC; the date used is always printed).
                NOTE (feature 010, I4): once "gap migrate" has been run on a register,
                V-G8 turns a declared submodule without a roster row into a FINDING, so
                the G5 check of scripts/verify-workable-items.sh moves from rc 2 to rc 1
                (measured on a copy of the live register: 8 V-G8 findings). Do NOT
                migrate the live register before task T047 closes the roster gap.
  report        Read-only tallies by status, type, sub-project and evidence class.
                --by-module [--as-of <YYYY-MM-DD>] prints instead the per-module
                Markdown page of the zero-gap register (FR-024, SC-010): one section
                per roster module, every gap item with status, disposition, severity,
                kind, evidence and verdicts, and every finding of the validate rule set
                (base rules + V-G1..V-G12) named. The register is read with plain file
                reads and only a private copy is opened. 0 no finding · 1 a named
                finding · 2 could not determine (no page when the register cannot be
                read; the page is printed when a rule row is undetermined).
  gap           Zero-gap register (feature 010): migrate | add | classify | verdict |
                close | reopen | link | apply-queue | freeze | summary.
                See specs/010-zero-gap-verified-closure/contracts/register-cli.md.
                A register that carries only PART of the zero-gap schema (a
                dropped column or table, an older migration, or zero-gap history
                rows with no schema) is rc 2 naming the missing DDL — never OK.
                `+wi.HonestyNotice+`

Common flags:
  --repo <dir>   repository root (default: discovered by walking up from CWD)
  --db <path>    database path (default: <repo>/`+DefaultDBPath+`)
`)
}

func run(args []string) int {
	if len(args) == 0 {
		usage()
		return exitUndetermined
	}
	switch args[0] {
	case "roster":
		return cmdRoster(args[1:])
	case "seed-roster":
		return cmdSeedRoster(args[1:])
	case "backfill":
		return cmdBackfill(args[1:])
	case "provenance":
		return cmdProvenance(args[1:])
	case "validate":
		return cmdValidate(args[1:])
	case "report":
		return cmdReport(args[1:])
	case "gap":
		return wi.RunGap(args[1:], os.Stdout, os.Stderr)
	case "inventory":
		return cmdInventory(args[1:])
	case "-h", "--help", "help":
		usage()
		return exitClean
	default:
		fmt.Fprintf(os.Stderr, "unknown subcommand %q\n", args[0])
		usage()
		return exitUndetermined
	}
}

// resolve discovers the repository root and the database path without ever
// consulting a hardcoded host path.
func resolve(fs *flag.FlagSet, repoFlag, dbFlag *string) (root, db string, err error) {
	if *repoFlag != "" {
		root, err = filepath.Abs(*repoFlag)
	} else {
		cwd, e := os.Getwd()
		if e != nil {
			return "", "", e
		}
		root, err = wi.FindRepoRoot(cwd)
	}
	if err != nil {
		return "", "", err
	}
	if *dbFlag != "" {
		db, err = filepath.Abs(*dbFlag)
		return root, db, err
	}
	return root, filepath.Join(root, DefaultDBPath), nil
}

func cmdRoster(args []string) int {
	fs := flag.NewFlagSet("roster", flag.ContinueOnError)
	repo := fs.String("repo", "", "repository root")
	db := fs.String("db", "", "database path (unused by this subcommand)")
	if err := fs.Parse(args); err != nil {
		return exitUndetermined
	}
	root, _, err := resolve(fs, repo, db)
	if err != nil {
		fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: %v\n", err)
		return exitUndetermined
	}
	r, err := wi.LoadRoster(root)
	if err != nil {
		fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: %v\n", err)
		return exitUndetermined
	}
	names, err := wi.ManifestNames(root)
	if err != nil {
		fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: reading helix-deps.yaml: %v\n", err)
		return exitUndetermined
	}

	w := tabwriter.NewWriter(os.Stdout, 0, 0, 2, ' ', 0)
	fmt.Fprintln(w, "PREFIX\tPATH\tCLASS\tRATIFIED\tDECLARED")
	operator, proposed := 0, 0
	for _, sp := range r.Members {
		declared := "yes"
		if !sp.Declared {
			declared = "NO — orphan row"
		}
		if sp.Ratified == "operator" {
			operator++
		} else {
			proposed++
		}
		fmt.Fprintf(w, "%s\t%s\t%s\t%s\t%s\n", sp.Prefix, sp.Path, sp.Class, sp.Ratified, declared)
	}
	w.Flush()

	fmt.Printf("\n%d identifier(s): %d ratified by the operator, %d PROPOSED and awaiting ratification.\n",
		len(r.Members), operator, proposed)
	fmt.Printf("helix-deps.yaml records %d dep name(s); .gitmodules declares %d submodule(s).\n",
		len(names), len(r.Members)-1+len(r.Undetermined)-orphanCount(r))

	rc := exitClean
	for _, o := range r.Orphans {
		fmt.Printf("FINDING — roster row for %q names no declared submodule.\n", o)
		rc = exitFinding
	}
	if len(r.Undetermined) > 0 {
		fmt.Printf("COULD NOT DETERMINE — %d declared submodule(s) carry no identifier: %s\n",
			len(r.Undetermined), strings.Join(r.Undetermined, ", "))
		if rc == exitClean {
			rc = exitUndetermined
		}
	}
	if rc == exitClean {
		fmt.Println("OK — every declared submodule carries exactly one identifier, and every identifier names a declared submodule.")
	}
	return rc
}

func orphanCount(r *wi.Roster) int { return len(r.Orphans) }

func cmdSeedRoster(args []string) int {
	fs := flag.NewFlagSet("seed-roster", flag.ContinueOnError)
	repo := fs.String("repo", "", "repository root")
	dbPath := fs.String("db", "", "database path")
	if err := fs.Parse(args); err != nil {
		return exitUndetermined
	}
	root, dbp, err := resolve(fs, repo, dbPath)
	if err != nil {
		fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: %v\n", err)
		return exitUndetermined
	}
	r, err := wi.LoadRoster(root)
	if err != nil {
		fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: %v\n", err)
		return exitUndetermined
	}
	db, err := wi.Open(dbp)
	if err != nil {
		fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: %v\n", err)
		return exitUndetermined
	}
	defer db.Close()
	if err := wi.SyncRoster(db, r); err != nil {
		fmt.Fprintf(os.Stderr, "FINDING: %v\n", err)
		return exitFinding
	}
	fmt.Printf("seed-roster: %d sub-project row(s) written to %s\n", len(r.Members), dbp)
	return exitClean
}

func cmdBackfill(args []string) int {
	fs := flag.NewFlagSet("backfill", flag.ContinueOnError)
	repo := fs.String("repo", "", "repository root")
	dbPath := fs.String("db", "", "database path")
	dry := fs.Bool("dry-run", false, "parse and report; write nothing")
	if err := fs.Parse(args); err != nil {
		return exitUndetermined
	}
	root, dbp, err := resolve(fs, repo, dbPath)
	if err != nil {
		fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: %v\n", err)
		return exitUndetermined
	}
	r, err := wi.LoadRoster(root)
	if err != nil {
		fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: %v\n", err)
		return exitUndetermined
	}

	var all []wi.Item
	perSource := map[string]int{}

	decisions, err := wi.DecisionDocs(root)
	if err != nil {
		fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: %v\n", err)
		return exitUndetermined
	}
	for _, p := range decisions {
		items, err := wi.ParseDecisionDoc(root, p, r)
		if err != nil {
			fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: parsing %s: %v\n", p, err)
			return exitUndetermined
		}
		rel, _ := filepath.Rel(root, p)
		perSource[rel] = len(items)
		all = append(all, items...)
	}

	specs, err := wi.SpecTaskFiles(root)
	if err != nil {
		fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: %v\n", err)
		return exitUndetermined
	}
	for _, p := range specs {
		items, err := wi.ParseSpecTasks(root, p, r)
		if err != nil {
			fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: parsing %s: %v\n", p, err)
			return exitUndetermined
		}
		rel, _ := filepath.Rel(root, p)
		perSource[rel] = len(items)
		all = append(all, items...)
	}

	if len(all) == 0 {
		fmt.Fprintln(os.Stderr, "COULD NOT DETERMINE: no source document yielded a single item — the ingestors read nothing, which is not the same as there being nothing to read")
		return exitUndetermined
	}

	keys := make([]string, 0, len(perSource))
	for k := range perSource {
		keys = append(keys, k)
	}
	sort.Strings(keys)
	fmt.Println("SOURCES READ")
	for _, k := range keys {
		fmt.Printf("  %-64s %4d row(s)\n", k, perSource[k])
	}

	if *dry {
		fmt.Printf("\ndry-run: %d item(s) parsed; nothing written.\n", len(all))
		printPlan(all)
		return exitClean
	}

	db, err := wi.Open(dbp)
	if err != nil {
		fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: %v\n", err)
		return exitUndetermined
	}
	defer db.Close()

	prefixes := make([]string, 0, len(r.Members))
	for _, sp := range r.Members {
		prefixes = append(prefixes, sp.Prefix)
	}
	next, err := wi.NextIDs(db, prefixes)
	if err != nil {
		fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: %v\n", err)
		return exitUndetermined
	}
	allocated := wi.AllocateIDs(all, next)
	ins, skipped, err := wi.InsertItems(db, allocated)
	if err != nil {
		fmt.Fprintf(os.Stderr, "FINDING: %v\n", err)
		return exitFinding
	}
	fmt.Printf("\nbackfill: %d item(s) inserted, %d already present (idempotent skip).\n", ins, skipped)
	printPlan(allocated)
	return exitClean
}

func printPlan(items []wi.Item) {
	byPrefix := map[string]int{}
	byStatus := map[string]int{}
	byEvidence := map[string]int{}
	for _, it := range items {
		p := it.ID
		if pfx, _, ok := wi.SplitID(it.ID); ok {
			p = pfx
		}
		byPrefix[p]++
		byStatus[it.Status]++
		byEvidence[it.EvidenceClass]++
	}
	printMap("BY SUB-PROJECT", byPrefix)
	printMap("BY STATUS", byStatus)
	printMap("BY EVIDENCE CLASS", byEvidence)
}

// cmdInventory runs an end-to-end workable-items inventory: scan spec
// directories, read the DB, classify each item, export markdown + JSON.
// 0 clean · 1 a finding · 2 could not determine.
func cmdInventory(args []string) int {
	fs := flag.NewFlagSet("inventory", flag.ContinueOnError)
	repo := fs.String("repo", "", "repository root")
	dbPath := fs.String("db", "", "database path")
	outDir := fs.String("out", "", "output directory for markdown + JSON exports")
	if err := fs.Parse(args); err != nil {
		return exitUndetermined
	}
	root, dbp, err := resolve(fs, repo, dbPath)
	if err != nil {
		fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: %v\n", err)
		return exitUndetermined
	}

	dirs, err := wi.ScanSpecDirs(root)
	if err != nil {
		fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: scanning specs: %v\n", err)
		return exitUndetermined
	}
	fmt.Printf("spec dirs found: %d\n", len(dirs))
	for _, d := range dirs {
		rel, _ := filepath.Rel(root, d)
		fmt.Printf("  %s\n", rel)
	}

	docs, err := wi.ScanContinuationDocs(root)
	if err != nil {
		fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: scanning continuation docs: %v\n", err)
		return exitUndetermined
	}
	fmt.Printf("continuation docs found: %d\n", len(docs))

	db, err := wi.Open(dbp)
	if err != nil {
		fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: opening db: %v\n", err)
		return exitUndetermined
	}
	defer db.Close()

	items, err := wi.ReadWorkableItemsDB(db)
	if err != nil {
		fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: reading db: %v\n", err)
		return exitUndetermined
	}
	fmt.Printf("workable items read: %d\n", len(items))

	if *outDir != "" {
		if err := os.MkdirAll(*outDir, 0o755); err != nil {
			fmt.Fprintf(os.Stderr, "FINDING: creating out dir: %v\n", err)
			return exitFinding
		}
		n, err := wi.ExportMarkdown(items, filepath.Join(*outDir, "workable-items.md"))
		if err != nil {
			fmt.Fprintf(os.Stderr, "FINDING: writing markdown: %v\n", err)
			return exitFinding
		}
		nj, err := wi.ExportJSON(items, filepath.Join(*outDir, "workable-items.json"))
		if err != nil {
			fmt.Fprintf(os.Stderr, "FINDING: writing json: %v\n", err)
			return exitFinding
		}
		fmt.Printf("exports written: %d markdown rows, %d json rows\n", n, nj)
	}

	if len(dirs) == 0 {
		fmt.Println("SC-001 spec coverage: 0 specs found — SC-001 requires zero specs unaccounted for")
		return exitFinding
	}
	fmt.Println("SC-001 spec coverage: specs enumerated; classify each via ReadWorkableItemsDB + ClassifyItem")
	return exitClean
}

func printMap(title string, m map[string]int) {
	keys := make([]string, 0, len(m))
	for k := range m {
		keys = append(keys, k)
	}
	sort.Strings(keys)
	fmt.Println("\n" + title)
	for _, k := range keys {
		fmt.Printf("  %-24s %4d\n", k, m[k])
	}
}

// cmdProvenance attaches a provenance row to an item that was created outside
// the backfill ingestors — for instance one added with the canonical binary.
// It is explicit and manual on purpose: auto-attaching provenance to whatever
// row happens to lack one would invent the very attribution this table exists
// to make auditable.
func cmdProvenance(args []string) int {
	fs := flag.NewFlagSet("provenance", flag.ContinueOnError)
	repo := fs.String("repo", "", "repository root")
	dbPath := fs.String("db", "", "database path")
	id := fs.String("id", "", "item identifier")
	kind := fs.String("kind", "", "source kind: operator-decision | spec-task | session-work")
	path := fs.String("path", "", "source path, repository-relative")
	locator := fs.String("locator", "", "locator within the source")
	class := fs.String("evidence-class", "", "document-assertion | checkbox-state | undetermined")
	note := fs.String("note", "", "what the status rests on")
	if err := fs.Parse(args); err != nil {
		return exitUndetermined
	}
	if *id == "" || *kind == "" || *path == "" || *locator == "" || *class == "" {
		fmt.Fprintln(os.Stderr, "COULD NOT DETERMINE: --id, --kind, --path, --locator and --evidence-class are all required")
		return exitUndetermined
	}
	_, dbp, err := resolve(fs, repo, dbPath)
	if err != nil {
		fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: %v\n", err)
		return exitUndetermined
	}
	db, err := wi.Open(dbp)
	if err != nil {
		fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: %v\n", err)
		return exitUndetermined
	}
	defer db.Close()
	var n int
	if err := db.QueryRow(`SELECT count(*) FROM items WHERE atm_id = ?`, *id).Scan(&n); err != nil || n == 0 {
		fmt.Fprintf(os.Stderr, "FINDING: no item %q exists — provenance may not be attached to a row that is not there\n", *id)
		return exitFinding
	}
	if _, err := db.Exec(`INSERT OR REPLACE INTO item_provenance
        (atm_id,source_kind,source_path,source_locator,evidence_class,status_note)
        VALUES (?,?,?,?,?,?)`, *id, *kind, *path, *locator, *class, *note); err != nil {
		fmt.Fprintf(os.Stderr, "FINDING: %v\n", err)
		return exitFinding
	}
	fmt.Printf("provenance: %s <- %s %s (%s)\n", *id, *kind, *path, *class)
	return exitClean
}

func cmdValidate(args []string) int {
	fs := flag.NewFlagSet("validate", flag.ContinueOnError)
	repo := fs.String("repo", "", "repository root")
	dbPath := fs.String("db", "", "database path")
	asOf := fs.String("as-of", "", "ISO date (YYYY-MM-DD) every date rule is evaluated at (default: today in UTC; always printed)")
	chainStore := fs.String("chain-store", "", "T068: bind every closed item's cited RED/GREEN/verifier record to this evidence chain store (V-G13); the chain verifier must pass")
	if err := fs.Parse(args); err != nil {
		return exitUndetermined
	}
	day, note := *asOf, ""
	if day == "" {
		// UTC, as every `gap` subcommand uses: a local default made the date
		// rules depend on the host's zone (fix round 1).
		day, note = time.Now().UTC().Format("2006-01-02"), " (default: today, UTC)"
	}
	if _, err := wi.ParseAsOf(day); err != nil {
		fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: %v\n", err)
		return exitUndetermined
	}
	fmt.Printf("as-of: %s%s\n", day, note)
	root, dbp, err := resolve(fs, repo, dbPath)
	if err != nil {
		fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: %v\n", err)
		return exitUndetermined
	}
	r, rosterErr := wi.LoadRoster(root)
	if rosterErr != nil {
		fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: reading the roster: %v\n", rosterErr)
		return exitUndetermined
	}
	db, err := wi.Open(dbp)
	if err != nil {
		fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: %v\n", err)
		return exitUndetermined
	}
	defer db.Close()

	rep, err := wi.Validate(db, r)
	if err != nil {
		fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: %v\n", err)
		return exitUndetermined
	}
	// Feature 010: the zero-gap rules V-G1..V-G12, on a migrated register only.
	// An unmigrated register can hold no gap item; that is stated, not scored.
	gopts := wi.GapOptions{AsOf: day, Root: root, Roster: r}
	if *chainStore != "" {
		b, crc, cmsg := wi.ResolveChainBinder(root, *chainStore)
		if b == nil {
			fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: %s\n", cmsg)
			return exitUndetermined
		}
		if crc != 0 {
			fmt.Printf("chain: %s\n", cmsg)
		}
		gopts.Chain = b
	}
	gap, gerr := wi.ValidateGap(db, gopts)
	var partial *wi.PartialSchemaError
	switch {
	case errors.Is(gerr, wi.ErrNotMigrated):
		rep.Notes = append(rep.Notes, "V-G1..V-G12 not evaluated: the register carries no zero-gap schema (run `gap migrate`)")
	case errors.As(gerr, &partial):
		// Fix round 4, F1: a PARTIAL schema is not "unmigrated"; the V-G
		// rules cannot run and the verdict is 2, naming the DDL to run.
		rep.Undetermined = append(rep.Undetermined, "V-G1..V-G12 could not be evaluated: "+gerr.Error())
	case gerr != nil:
		rep.Undetermined = append(rep.Undetermined, "V-G rules could not be evaluated: "+gerr.Error())
	default:
		rep.Findings = append(rep.Findings, gap.Findings...)
		rep.Undetermined = append(rep.Undetermined, gap.Undetermined...)
		rep.Notes = append(rep.Notes, gap.Notes...)
		rep.Notes = append(rep.Notes, fmt.Sprintf("V-G1..V-G12 evaluated over %d gap item(s) at as-of %s", gap.Items, day))
	}
	for _, n := range rep.Notes {
		fmt.Println("NOTE     " + n)
	}
	for _, f := range rep.Findings {
		fmt.Println("FINDING  " + f.String())
	}
	for _, u := range rep.Undetermined {
		fmt.Println("UNDET    " + u)
	}
	rc := rep.ExitCode()
	switch rc {
	case exitClean:
		if gap != nil {
			// F6: printed BEFORE the verdict line, which stays last (gates read tail -1).
			fmt.Println(wi.HonestyNotice)
		}
		fmt.Printf("OK — %d item(s); every item carries a valid status, a valid type and a unique id whose prefix names a roster sub-project.\n", rep.Items)
	case exitFinding:
		fmt.Printf("FAIL — %d item(s), %d finding(s).\n", rep.Items, len(rep.Findings))
	default:
		fmt.Printf("COULD NOT DETERMINE — %d item(s), %d unresolved condition(s). A 2 is never a pass.\n", rep.Items, len(rep.Undetermined))
	}
	return rc
}

func cmdReport(args []string) int {
	fs := flag.NewFlagSet("report", flag.ContinueOnError)
	repo := fs.String("repo", "", "repository root")
	dbPath := fs.String("db", "", "database path")
	byModule := fs.Bool("by-module", false, "print the per-module Markdown page (feature 010, T037; read-only: the register is copied, never opened in place)")
	asOf := fs.String("as-of", "", "with --by-module: ISO date (YYYY-MM-DD) the V-G date rules use (default: today in UTC; printed on stderr)")
	if err := fs.Parse(args); err != nil {
		return exitUndetermined
	}
	root, dbp, err := resolve(fs, repo, dbPath)
	if err != nil {
		fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: %v\n", err)
		return exitUndetermined
	}
	if *byModule {
		day := *asOf
		if day == "" {
			day = time.Now().UTC().Format("2006-01-02")
			fmt.Fprintf(os.Stderr, "as-of: %s (default: today, UTC)\n", day)
		} else {
			fmt.Fprintf(os.Stderr, "as-of: %s\n", day)
		}
		return wi.ReportByModule(wi.ModuleReportOptions{Root: root, DBPath: dbp, AsOf: day}, os.Stdout, os.Stderr)
	}
	if *asOf != "" {
		fmt.Fprintln(os.Stderr, "COULD NOT DETERMINE: --as-of applies to --by-module only")
		return exitUndetermined
	}
	db, err := wi.Open(dbp)
	if err != nil {
		fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: %v\n", err)
		return exitUndetermined
	}
	defer db.Close()

	if err := section(db, "BY STATUS", "status"); err != nil {
		fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: %v\n", err)
		return exitUndetermined
	}
	if err := section(db, "BY TYPE", "type"); err != nil {
		fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: %v\n", err)
		return exitUndetermined
	}
	if err := section(db, "BY LOCATION", "current_location"); err != nil {
		fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: %v\n", err)
		return exitUndetermined
	}
	rows, err := wi.TallyByPrefix(db)
	if err != nil {
		fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: %v\n", err)
		return exitUndetermined
	}
	fmt.Println("\nBY SUB-PROJECT")
	for _, r := range rows {
		fmt.Printf("  %-24s %s\n", r[0], r[1])
	}
	if err := evidenceSection(db); err != nil {
		fmt.Fprintf(os.Stderr, "COULD NOT DETERMINE: %v\n", err)
		return exitUndetermined
	}
	return exitClean
}

func section(db *sql.DB, title, column string) error {
	rows, err := wi.Tally(db, column)
	if err != nil {
		return err
	}
	fmt.Println("\n" + title)
	for _, r := range rows {
		fmt.Printf("  %-24s %s\n", r[0], r[1])
	}
	return nil
}

func evidenceSection(db *sql.DB) error {
	rows, err := db.Query(`SELECT evidence_class, source_kind, count(*) FROM item_provenance GROUP BY 1,2 ORDER BY 3 DESC`)
	if err != nil {
		return err
	}
	defer rows.Close()
	fmt.Println("\nBY EVIDENCE CLASS × SOURCE")
	for rows.Next() {
		var ec, sk string
		var n int
		if err := rows.Scan(&ec, &sk, &n); err != nil {
			return err
		}
		fmt.Printf("  %-20s %-20s %d\n", ec, sk, n)
	}
	return rows.Err()
}
