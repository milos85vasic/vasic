#!/usr/bin/env bash
# scripts/zero-gap-scan-records.sh — feature 010 record scanner (task T062, FR-020, SC-008).
#
# WHAT IT DETECTS, over the records feature 010 PRODUCES (scope below):
#   guessing   a causal statement that hedges: a sentence holding a causal marker
#              (because / due to / caused by / root cause / reason is / result of / since the)
#              AND a hedge word (likely / probably / maybe / seems / appears / perhaps /
#              presumably / possibly / might be / could be). Constitution 11.4.6 requires
#              UNCONFIRMED: / UNKNOWN: / PENDING_FORENSICS: instead; a line carrying one of
#              those markers is the permitted form and is not a finding. A hedge inside
#              quotes or backticks is a MENTION of the word (a rule text), not a use.
#   credential a credential-shaped literal: AWS key id, PEM private-key armour, vendor token
#              prefixes (gh*_, github_pat_, glpat-, xox*-), JWT, scheme://user:secret@host,
#              and `password|secret|api_key ... = VALUE` with VALUE 8+ chars holding a digit
#              or symbol and no placeholder token. The matched VALUE is never printed.
#   private    private-text leakage: an 8-word shingle (case/punctuation-folded) of a PRIVATE
#              source (default <root>/workshop/chapters) appearing in a scoped record.
#              Only path:line and a 12-hex shingle digest are printed, never the text.
#              With no private source present the layer is COULD-NOT-DETERMINE (rc 2): a
#              leak check that read nothing is never a pass. PDFs are read through pdftotext.
#              Any source it could not read (other binary such as DOCX or video, over 64 MiB,
#              unreadable, symlink out of the root, PDF page without text) also makes the
#              result rc 2; only the reason, a count and the file's sha256 are printed.
#              The one exception is a file whose sha256 is in docs/zero-gap/scan-records-known-unread.tsv
#              (operator decision 2026-12-26): it is accepted as not read, and the count is
#              printed on every run. A new or changed file is not in the list, so still rc 2.
#              Text inside a listed file, or inside pictures of a PDF page that also has a
#              text layer, is NOT seen.
#              Only a-z and 0-9 count as words and a run never crosses a line end, so non-Latin text
#              and a quote wrapped below eight words a line are NOT seen (VSC-490).
#
# SCOPE (derived at run time): tracked + untracked-not-ignored text files under
#   docs/zero-gap/ , specs/010-*/ , and, when present, the untracked evidence streams
#   .remember/logs/zero-gap/evidence/ ; minus the deliberately defective corpora under
#   _tests/fixtures/zero-gap/ . A record that is not UTF-8 text without NUL, is unreadable, absent or a
#   symlink, or lies in a directory that cannot be listed, is not skipped: the result is rc 2.
#   The evidence store counts as "not present" only when a part of its path really does not exist; a parent
#   that cannot be entered, is a file, or is a broken symlink is rc 2 (VSC-492).
#
# USAGE  zero-gap-scan-records.sh [--root <dir>] [--private-root <dir>] [--scope <relpath> | <relpath>]...
#        zero-gap-scan-records.sh --prove-failure
# ENV    ZG_SCAN_DISABLE=<layer>[,<layer>]  disables a layer (used ONLY by --prove-failure to show
#        each planted case really depends on its layer; a disabled layer is printed as DISABLED and
#        forces rc 2 so a disabled scan can never pass as clean).
# EXIT   0 clean (non-empty population fully read, every layer ran), 1 at least one FINDING (outranks 2),
#        2 could not determine (root not a git repo, empty population, an empty scope or one that matches no record,
#          a record that was not read, a known-unread list that is malformed or differs from HEAD, a private
#          source that was not read, a layer disabled or unable to run).
# Wired into: `workable-items-vsc gap freeze` (release gate). NOT a pre-push gate on main: the Z2 wiring written on
# branch rescue/n7-010-umbrella was not ported (see the port note in docs/zero-gap/n7-s5-report.md).
set -uo pipefail
export LC_ALL=C LANG=C

SELF=$(readlink -f "${BASH_SOURCE[0]}" 2>/dev/null || echo "${BASH_SOURCE[0]}")
ROOT="" PRIVATE="" PROVE=0 EMPTY=0 NOPATH=""
SCOPES=()
while left=$#; [ "$left" -gt 0 ]; do
    case "$1" in
        --root) [ -z "${2:-}" ] && [ $# -gt 1 ] && NOPATH=$1; ROOT="${2:-}"; shift 2 ;;
        --private-root) [ -z "${2:-}" ] && [ $# -gt 1 ] && NOPATH=$1; PRIVATE="${2:-}"; shift 2 ;;
        --scope) [ -z "${2:-}" ] && [ $# -gt 1 ] && EMPTY=1; SCOPES+=("${2:-}"); shift 2 ;;
        --prove-failure) PROVE=1; shift ;;
        -*) echo "COULD-NOT-INSPECT arguments unknown-argument"; echo "VERDICT UNDETERMINED (rc 2)"; exit 2 ;;
        *) [ -n "$1" ] || EMPTY=1; SCOPES+=("$1"); shift ;;   # quickstart form: positional scope paths, relative to --root
    esac
    # a failed shift would loop for ever
    [ $# -lt "$left" ] || { echo "COULD-NOT-INSPECT arguments: option '$1' needs a value"; echo "VERDICT UNDETERMINED (rc 2)"; exit 2; }
done
if [ "$EMPTY" -eq 1 ]; then echo "COULD-NOT-INSPECT arguments: an empty scope names no record"; echo "VERDICT UNDETERMINED (rc 2)"; exit 2; fi
# an empty path (an unset variable) must not fall back to the default tree (VSC-496)
if [ -n "$NOPATH" ]; then echo "COULD-NOT-INSPECT arguments: option '$NOPATH' has an empty path"; echo "VERDICT UNDETERMINED (rc 2)"; exit 2; fi

# ---------------------------------------------------------------- the scanner (python3, stdlib only)
read -r -d '' PYSCAN <<'PYEOF' || true
import hashlib, os, re, subprocess, sys

root, private_arg, disable, scopes_arg, fixture_pfx = sys.argv[1:6]
disabled = set(x for x in disable.split(",") if x)
scopes = [s for s in scopes_arg.split("\n") if s]

def out(s):
    sys.stdout.write(s + "\n")

# ---- population
def git(args):
    return subprocess.run(["git", "-C", root] + args, capture_output=True)

if git(["rev-parse", "--is-inside-work-tree"]).returncode != 0:
    out("COULD-NOT-INSPECT root not-a-git-work-tree"); out("INSPECTED 0"); sys.exit(2)

specs = []
for s in scopes:
    if s.endswith("*"):
        base = os.path.dirname(s) or "."
        pat = os.path.basename(s)
        try:
            for n in sorted(os.listdir(os.path.join(root, base))):
                if n.startswith(pat[:-1]) and os.path.isdir(os.path.join(root, base, n)):
                    specs.append(os.path.join(base, n))
        except OSError:
            pass
    else:
        specs.append(s)

undet = []
files = set()
scope_files = [(s, set()) for s in scopes]   # which records each requested scope matched
for sp in specs:
    r = git(["ls-files", "-z", "--cached", "--others", "--exclude-standard", "--", sp])
    if r.returncode != 0:
        out("COULD-NOT-INSPECT %s git-ls-files-failed" % sp); sys.exit(2)
    if r.stderr.strip():   # git warns and still exits 0 when it cannot open a directory
        undet.append("scope %s: git could not list every directory" % sp)
    for p in r.stdout.split(b"\0"):
        if p:
            files.add(p.decode("utf-8", "surrogateescape"))
            for sc, got in scope_files:
                if sc == sp or (sc.endswith("*") and sp.startswith(sc[:-1])):
                    got.add(p.decode("utf-8", "surrogateescape"))
# untracked, git-ignored evidence streams are records too
ev = ".remember/logs/zero-gap/evidence"
evabs = os.path.join(root, ev)
def ev_state():
    """'present', 'absent' (a component really does not exist) or why that cannot be told."""
    cur = root
    parts = ev.split("/")
    for i, part in enumerate(parts, 1):
        cur = os.path.join(cur, part)
        try:
            os.lstat(cur)
        except FileNotFoundError:
            return "absent"
        except OSError as e:
            return "%s: %s" % ("/".join(parts[:i]), e.strerror)
        if i < len(parts):   # a parent may be a symlink, but one that leads nowhere hides the store
            try:
                os.stat(cur)
            except OSError as e:
                return "%s: broken symlink or unreachable (%s)" % ("/".join(parts[:i]), e.strerror)
    return "present"
state = ev_state()
if state not in ("present", "absent"):
    undet.append("evidence store cannot be reached, %s" % state)
if state == "present":
    if os.path.islink(evabs) or not os.path.isdir(evabs):
        undet.append("record %s is not a plain directory" % ev)
    for dp, dn, fn in os.walk(evabs, onerror=lambda e: undet.append("record directory under %s cannot be listed" % ev)):
        for f in fn + [d for d in dn if os.path.islink(os.path.join(dp, d))]:
            files.add(os.path.relpath(os.path.join(dp, f), root))

texts = []
for p in sorted(files):
    if p.startswith(fixture_pfx):
        continue
    ap = os.path.join(root, p)
    if os.path.islink(ap) or not os.path.isfile(ap):
        undet.append("record %s not read (absent, symlink or not a regular file)" % p); continue
    try:
        with open(ap, "rb") as fh:
            t = fh.read().decode("utf-8")
    except OSError:
        undet.append("record %s not read (unreadable)" % p); continue
    except UnicodeDecodeError:
        t = "\0"
    if "\0" in t:   # binary, UTF-16 and other encodings: the patterns would not match, so never a pass
        undet.append("record %s not read (not plain UTF-8 text)" % p); continue
    texts.append((p, t))

findings = []
def find(layer, p, ln, detail):
    findings.append((layer, p, ln, detail))

# ---- layer: guessing
CAUSAL = re.compile(r"\b(because|due to|caused by|root cause|the cause|reason is|result of|since the)\b", re.I)
HEDGE = re.compile(r"\b(likely|probably|maybe|seems|appears|perhaps|presumably|possibly|might be|could be)\b", re.I)
OKMARK = re.compile(r"\b(UNCONFIRMED|UNKNOWN|PENDING_FORENSICS)\s*:")
QUOTED = re.compile(r"`[^`]*`|\"[^\"]*\"|'[^']*'|“[^”]*”")
def sentences(line):
    return re.split(r"(?<=[.;!?])\s+", line)
if "guessing" not in disabled:
    for p, t in texts:
        for i, line in enumerate(t.split("\n"), 1):
            if OKMARK.search(line):
                continue
            for s in sentences(line):
                s2 = QUOTED.sub(" ", s)
                if CAUSAL.search(s2) and HEDGE.search(s2):
                    find("guessing", p, i, "hedge=%s" % HEDGE.search(s2).group(0).lower())
                    break

# ---- layer: credential
PH = re.compile(r"(?i)(?:^|[^a-z0-9])(redacted|placeholder|example|changeme)(?:[^a-z0-9]|$)")
def valid_value(v):
    if len(v) < 8 or len(v) > 128: return False
    if not re.search(r"[0-9!@#$%^&*+=?~]", v) or not re.search(r"[A-Za-z]", v): return False
    if PH.search(v) or re.match(r"(?i)^your[_-]", v): return False
    if re.match(r"^[<{\[$%(`@]", v) or "***" in v or re.search(r"[xX]{3,}", v) or "..." in v or re.search(r"\$\{?[A-Za-z_]", v): return False
    return True
STRONG = [
    ("aws-key-id", re.compile(r"(?<![A-Za-z0-9+/])(AKIA|ASIA|AGPA|AIDA|AROA|ANPA|ANVA|AIPA)[A-Z0-9]{16}(?![A-Za-z0-9+/])")),
    ("private-key", re.compile(r"-----BEGIN [A-Z ]*PRIVATE KEY-----")),
    ("token-prefix", re.compile(r"gh[pousr]_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{30,}|glpat-[A-Za-z0-9_-]{20,}|xox[abprs]-[A-Za-z0-9-]{10,}|eyJ[A-Za-z0-9_-]{10,}\.eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}")),
]
URLPW = re.compile(r"[A-Za-z][A-Za-z0-9+.-]*://[^/@\s:]+:([^/@\s]+)@")
MARK = re.compile(r"(?i)\b(password|passwd|pwd|passphrase|secret|api[_-]?key)\b[`\"'*)\]]*\s*(?:[:=]|=>|->|\bis\b)\s*[`\"'*(\[]*([^\s`\"'*)\],;]+)")
if "credential" not in disabled:
    for p, t in texts:
        for i, line in enumerate(t.split("\n"), 1):
            hit = None
            for name, rx in STRONG:
                m = rx.search(line)
                if m: hit = (name, len(m.group(0))); break
            if not hit:
                m = URLPW.search(line)
                if m and len(m.group(1)) >= 4 and not PH.search(m.group(1)) and not re.match(r"[<{$%]", m.group(1)):
                    hit = ("url-password", len(m.group(1)))
            if not hit:
                for m in MARK.finditer(line):
                    if valid_value(m.group(2)):
                        hit = ("marker-value", len(m.group(2))); break
            if hit:
                find("credential", p, i, "shape=%s [REDACTED len=%d]" % hit)

# ---- layer: private
# known-unread list: reason TAB file count TAB space-separated sha256 of each file's content
KNOWN = "docs/zero-gap/scan-records-known-unread.tsv"
known = {}
def load_known():
    kp = os.path.join(root, KNOWN)
    r = git(["show", "HEAD:./" + KNOWN])
    try:
        with open(kp, "rb") as fh:
            b = fh.read()
    except FileNotFoundError:
        b = None
    except OSError:
        return "unreadable"
    if b is None and r.returncode != 0:
        return None   # no list: nothing is accepted
    if r.returncode != 0 or r.stdout != b:
        return "differs from HEAD; only a committed list counts"
    for n, line in enumerate(b.decode("utf-8", "replace").splitlines(), 1):
        if not line or line.startswith("#"):
            continue
        c = line.split("\t")
        d = c[2].split(" ") if len(c) == 3 else []
        if not d or not c[0].strip() or c[1] != str(len(d)) or not all(re.fullmatch("[0-9a-f]{64}", x) for x in d) \
           or len(set(d)) != len(d) or any(x in known for x in d):
            return "line %d is malformed (reason, count, that many distinct sha256)" % n
        known.update((x, c[0]) for x in d)
    return None
read = set(p for p, _ in texts)
for sc, got in scope_files:
    if not got & read:
        undet.append("scope %s matches no readable record (mistyped?)" % sc)
def words(s):
    return re.sub(r"[^a-z0-9]+", " ", s.lower()).split()
SH = 8
if "private" in disabled:
    pass
else:
    priv = private_arg
    if not priv or not os.path.isdir(priv):
        undet.append("private: no private source directory present (%s); the leak layer read nothing" % (priv or "none"))
    else:
        shing = {}
        nfiles = 0
        skipped = {}   # reason -> count; names are not printed, they can be private themselves
        accepted = {}  # reason in the known-unread list -> digests met
        bad = load_known()
        if bad:
            known = {}; undet.append("private: %s: %s" % (KNOWN, bad))
        def skip(why, fp=None):   # fp: the file can be hashed, so the known-unread list may cover it
            if fp:
                h = hashlib.sha256()
                try:
                    with open(fp, "rb") as fh:
                        for blk in iter(lambda: fh.read(1 << 20), b""):
                            h.update(blk)
                except OSError:
                    why = "unreadable"
                else:
                    if h.hexdigest() in known:
                        accepted.setdefault(known[h.hexdigest()], set()).add(h.hexdigest()); return
                    out("UNLISTED private source sha256=%s (%s)" % (h.hexdigest(), why))
            skipped[why] = skipped.get(why, 0) + 1
        real = os.path.realpath(priv) + os.sep
        for dp, dn, fn in os.walk(priv, onerror=lambda e: skip("unreadable")):
            dn.sort()
            for f in sorted(fn + [d for d in dn if os.path.islink(os.path.join(dp, d))]):
                fp = os.path.join(dp, f)
                if os.path.islink(fp):   # not followed; a target inside the root is read on its own
                    if not (os.path.realpath(fp) + os.sep).startswith(real) or not os.path.exists(fp):
                        skip("symlink leaving the root or broken")
                    continue
                try:
                    if not os.path.isfile(fp):
                        skip("not a regular file"); continue
                    if os.path.getsize(fp) > 64 * 1024 * 1024:
                        skip("over 64 MiB", fp); continue  # bounded read: never slurp a multi-GB recording into memory
                    with open(fp, "rb") as fh:
                        b = fh.read()
                except OSError:
                    skip("unreadable"); continue
                if b[:1024].find(b"%PDF-") >= 0:
                    try:
                        r = subprocess.run(["pdftotext", "-q", "-enc", "UTF-8", fp, "-"], capture_output=True, timeout=120)
                    except (OSError, subprocess.TimeoutExpired):
                        skip("pdf, pdftotext absent or timed out"); continue
                    pages = r.stdout.decode("utf-8", "replace").split("\f")[:-1]   # pdftotext ends every page with \f
                    if r.returncode != 0 or not pages or not all(words(pg) for pg in pages):
                        skip("pdf not extractable or with a page without text", fp)
                    b = r.stdout
                elif b"\0" in b[:8192]:
                    skip("binary", fp); continue
                nfiles += 1
                w = words(b.decode("utf-8", "replace"))
                for k in range(0, max(0, len(w) - SH + 1)):
                    shing[hashlib.sha1(" ".join(w[k:k+SH]).encode()).digest()[:8]] = 1
        for why in sorted(accepted):
            out("KNOWN-UNREAD private: %d listed file(s) not read, a leak from them would not be seen: %s" % (len(accepted[why]), why))
        met = sum(len(x) for x in accepted.values())
        if met < len(known):
            out("NOTE private: %d listed file(s) not met under this private root" % (len(known) - met))
        for why in sorted(skipped):
            undet.append("private: %d private source(s) not read (%s); a leak from them would not be seen" % (skipped[why], why))
        if nfiles == 0 or not shing:
            undet.append("private: private source directory holds no readable text; the leak layer read nothing")
        else:
            for p, t in texts:
                for i, line in enumerate(t.split("\n"), 1):
                    w = words(line)
                    for k in range(0, max(0, len(w) - SH + 1)):
                        h = hashlib.sha1(" ".join(w[k:k+SH]).encode()).digest()
                        if h[:8] in shing:
                            find("private", p, i, "shingle=%s" % h.hex()[:12]); break
for d in sorted(disabled):
    undet.append("%s: layer DISABLED (ZG_SCAN_DISABLE); a disabled scan cannot pass" % d)

findings.sort()
for layer, p, ln, d in findings:
    out("FINDING %s %s:%d %s" % (layer, p, ln, d))
for u in undet:
    out("COULD-NOT-INSPECT %s" % u)
pop = hashlib.sha256("\n".join(p for p, _ in texts).encode("utf-8", "surrogateescape")).hexdigest()
out("INSPECTED %d" % len(texts))
out("POPULATION-SHA %s" % pop)
if not texts:
    out("COULD-NOT-INSPECT empty population"); out("VERDICT UNDETERMINED (rc 2)"); sys.exit(2)
if findings:
    out("VERDICT VIOLATED (rc 1) %d finding(s)" % len(findings)); sys.exit(1)
if undet:
    out("VERDICT UNDETERMINED (rc 2)"); sys.exit(2)
out("VERDICT HOLDS (rc 0)"); sys.exit(0)
PYEOF

run_scan() { # $1 root $2 private-root $3.. scopes
    local r=$1 p=$2; shift 2
    local sc
    if [ "$#" -eq 0 ]; then set -- docs/zero-gap "specs/010-*"; fi
    sc=$(printf '%s\n' "$@")
    python3 -I -c "$PYSCAN" "$r" "$p" "${ZG_SCAN_DISABLE:-}" "$sc" "_tests/fixtures/zero-gap/"
}

# ---------------------------------------------------------------- paired proof
prove_failure() {
    local T fails=0 undet=0 rc o
    command -v git >/dev/null 2>&1 && command -v python3 >/dev/null 2>&1 || { echo "prove-failure: git or python3 missing"; return 2; }
    T=$(mktemp -d "${TMPDIR:-/tmp}/zg-scanrec.XXXXXX") || { echo "prove-failure: no temp dir"; return 2; }
    trap 'rm -rf "$T"' RETURN
    mkdir -p "$T/priv" "$T/repo/docs/zero-gap" "$T/repo/specs/010-x"
    git -C "$T/repo" init -q 2>/dev/null || { echo "prove-failure: git init failed"; return 2; }
    # a private source: one distinctive 12-word sentence
    echo "the migrating heron negotiated seventeen quiet lanterns beside every frozen orchard gate" >"$T/priv/session.txt"
    # control: clean prose, a permitted UNCONFIRMED form, a quoted mention of a hedge word
    cat >"$T/repo/docs/zero-gap/control.md" <<'EOF'
The gate failed because the fixture was missing.
The cause: UNCONFIRMED: probably the cache, not yet measured because the log rotated.
Rule text: never write "probably" in a causal statement because it is a guess.
EOF
    echo "A clean spec note." >"$T/repo/specs/010-x/control.md"   # every default scope must match a record
    assert() { # name expected-rc must-contain
        local name=$1 want=$2 needle=$3
        o=$(run_scan "$T/repo" "$T/priv" 2>&1); rc=$?
        if [ "$rc" -ne "$want" ]; then echo "  FAIL $name: rc=$rc want=$want"; echo "$o" | sed 's/^/    /'; fails=$((fails+1)); return; fi
        if [ -n "$needle" ] && ! printf '%s\n' "$o" | grep -q -- "$needle"; then echo "  FAIL $name: output lacks '$needle'"; fails=$((fails+1)); return; fi
        echo "  ok   $name (rc=$rc)"
    }
    assert "C0 control corpus is clean" 0 "VERDICT HOLDS"
    # planted: guessing
    echo "The sweep stalled because the host was probably under load." >"$T/repo/docs/zero-gap/bad-guess.md"
    assert "M1 hedged causal statement is caught" 1 "FINDING guessing docs/zero-gap/bad-guess.md:1"
    ZG_SCAN_DISABLE=guessing assert "M1b with the guessing layer disabled the corpus is NOT clean (rc 2, never 0)" 2 "DISABLED"
    rm "$T/repo/docs/zero-gap/bad-guess.md"
    # planted: credential (constructed at proof time so no secret-shaped text sits in this file at rest)
    local k1="AKIA""ABCDEFGH12345678" k2="gh""p_$(printf 'a1B2c3D4e5%.0s' 1 2 3 4)"
    printf 'key id %s in a note\n' "$k1" >"$T/repo/docs/zero-gap/bad-aws.md"
    assert "M2 AWS key id is caught and the value is not printed" 1 "FINDING credential docs/zero-gap/bad-aws.md:1 shape=aws-key-id"
    if run_scan "$T/repo" "$T/priv" 2>&1 | grep -q "$k1"; then echo "  FAIL M2b the matched value was printed"; fails=$((fails+1)); else echo "  ok   M2b matched value is not printed"; fi
    rm "$T/repo/docs/zero-gap/bad-aws.md"
    printf 'token %s\n' "$k2" >"$T/repo/docs/zero-gap/bad-tok.md"
    assert "M3 vendor token prefix is caught" 1 "shape=token-prefix"
    rm "$T/repo/docs/zero-gap/bad-tok.md"
    local k3="Zk8%q2""Lm9x"
    printf 'db password: %s\n' "$k3" >"$T/repo/specs/010-x/bad-pw.md"
    assert "M4 marker=value password is caught in specs/010-*" 1 "FINDING credential specs/010-x/bad-pw.md:1 shape=marker-value"
    printf 'password: <your-password-here>\n' >"$T/repo/specs/010-x/bad-pw.md"
    assert "C1 a placeholder password is not a finding" 0 "VERDICT HOLDS"
    rm "$T/repo/specs/010-x/bad-pw.md"
    # planted: private leak
    echo "He said: the migrating heron negotiated seventeen quiet lanterns beside every frozen orchard gate, loudly." >"$T/repo/docs/zero-gap/bad-leak.md"
    assert "M5 verbatim private text is caught by shingle and not printed" 1 "FINDING private docs/zero-gap/bad-leak.md:1"
    if run_scan "$T/repo" "$T/priv" 2>&1 | grep -qi "heron"; then echo "  FAIL M5b private text printed"; fails=$((fails+1)); else echo "  ok   M5b private text is not printed"; fi
    ZG_SCAN_DISABLE=private assert "M5c with the private layer disabled the result is rc 2, never a pass" 2 "DISABLED"
    rm "$T/repo/docs/zero-gap/bad-leak.md"
    # no private source present => rc 2
    o=$(run_scan "$T/repo" "$T/nonexistent" 2>&1); rc=$?
    if [ "$rc" -eq 2 ] && printf '%s\n' "$o" | grep -q "no private source"; then echo "  ok   M6 absent private source is rc 2 (a leak check that read nothing is not a pass)"; else echo "  FAIL M6 rc=$rc"; fails=$((fails+1)); fi
    # a private source that is present but not read is never a pass
    printf 'x\0y\n' >"$T/priv/rec.bin"
    assert "M9 a binary private source is rc 2, never HOLDS" 2 "private: 1 private source.*binary"
    rm "$T/priv/rec.bin"
    # the known-unread list: committed data, one sha256 per accepted file
    local K="$T/repo/docs/zero-gap/scan-records-known-unread.tsv" d1 d2
    commit() { git -C "$T/repo" add -- docs specs && git -C "$T/repo" -c user.email=t@localhost -c user.name=t commit -q -m x; }
    printf 'x\0y\n' >"$T/priv/rec.bin"; truncate -s 65M "$T/priv/big.mp4"
    d1=$(sha256sum <"$T/priv/rec.bin" | cut -c1-64); d2=$(sha256sum <"$T/priv/big.mp4" | cut -c1-64)
    printf '# list\nplanted recording\t2\t%s %s\n' "$d1" "$d2" >"$K"
    assert "M16 a list that is not committed accepts nothing" 2 "differs from HEAD"
    commit
    assert "C4 committed listed files are accepted and counted" 0 "KNOWN-UNREAD private: 2 listed"
    printf 'z\0y\n' >"$T/priv/new.bin"
    assert "M17 a new unread file beside listed ones is rc 2" 2 "private: 1 private source.*binary"
    rm "$T/priv/new.bin"; printf 'w' >>"$T/priv/rec.bin"
    assert "M18 a listed file whose content changed is rc 2" 2 "private: 1 private source.*binary"
    printf 'x\0y\n' >"$T/priv/rec.bin"
    echo "He said: the migrating heron negotiated seventeen quiet lanterns beside every frozen orchard gate." >"$T/repo/docs/zero-gap/bad-leak.md"
    assert "M19 the list does not hide a leak from a readable source" 1 "FINDING private"
    rm "$T/repo/docs/zero-gap/bad-leak.md"
    sed -i.bak "s/$d1/$(printf '%064d' 7)/" "$K"; rm -f "$K.bak"
    assert "M20 a tampered entry is rc 2" 2 "differs from HEAD"
    commit
    assert "M20b a tampered entry is rc 2 even when committed" 2 "private: 1 private source.*binary"
    printf 'planted recording\t3\t%s %s\n' "$d1" "$d2" >"$K"; commit
    assert "M20c a list line whose count is wrong is rc 2" 2 "line 1 is malformed"
    git -C "$T/repo" rm -q -f "$K"; commit; rm "$T/priv/rec.bin" "$T/priv/big.mp4"
    # the record side: what was not read is never a pass
    printf 'token %s\n' "$k2" | iconv -f UTF-8 -t UTF-16 >"$T/repo/docs/zero-gap/wide.md"
    assert "M21 a UTF-16 record is rc 2" 2 "record docs/zero-gap/wide.md not read"
    rm "$T/repo/docs/zero-gap/wide.md"
    local ev="$T/repo/.remember/logs/zero-gap/evidence"; mkdir -p "$ev/s"; echo "clean" >"$ev/s/a.txt"
    echo ".remember/" >"$T/repo/.gitignore"
    assert "C5 a readable evidence store is clean" 0 "VERDICT HOLDS"
    o=$(timeout 60 bash "$SELF" --root "$T/repo" --private-root "$T/priv" --scope "" 2>&1); rc=$?
    if [ "$rc" -eq 2 ] && printf '%s\n' "$o" | grep -q "empty scope"; then echo "  ok   M22 an empty scope is rc 2 although an evidence store is present"; else echo "  FAIL M22 rc=$rc"; fails=$((fails+1)); fi
    o=$(timeout 10 bash "$SELF" --root 2>&1); rc=$?
    if [ "$rc" -eq 2 ] && printf '%s\n' "$o" | grep -q "needs a value"; then echo "  ok   M23 an option without its value is rc 2, not an endless loop"; else echo "  FAIL M23 rc=$rc"; fails=$((fails+1)); fi
    # run from a copy inside the clean corpus, so that the old fallback to the script's own tree ends rc 0 (VSC-496)
    mkdir "$T/repo/scripts"; cp "$SELF" "$T/repo/scripts/scan.sh"
    o=$(timeout 60 bash "$T/repo/scripts/scan.sh" --private-root "$T/priv" 2>&1); rc=$?
    if [ "$rc" -eq 0 ]; then echo "  ok   C7 without --root the script's own tree is scanned"; else echo "  FAIL C7 rc=$rc"; fails=$((fails+1)); fi
    o=$(timeout 60 bash "$T/repo/scripts/scan.sh" --root "" --private-root "$T/priv" 2>&1); rc=$?
    if [ "$rc" -eq 2 ] && printf '%s\n' "$o" | grep -q "option '--root' has an empty path"; then echo "  ok   M32 an empty --root is rc 2, not a scan of the script's own tree"; else echo "  FAIL M32 rc=$rc"; fails=$((fails+1)); fi
    o=$(timeout 60 bash "$SELF" --root "$T/repo" --private-root "" 2>&1); rc=$?
    if [ "$rc" -eq 2 ] && printf '%s\n' "$o" | grep -q "option '--private-root' has an empty path"; then echo "  ok   M33 an empty --private-root is rc 2"; else echo "  FAIL M33 rc=$rc"; fails=$((fails+1)); fi
    rm -r "$T/repo/scripts"
    # the store holds a finding; when a parent of the store is broken that must not turn into a pass (VSC-492)
    local zg="$T/repo/.remember/logs/zero-gap"
    echo "It broke because it was probably the cache." >"$ev/s/bad.txt"
    assert "M28 control: a finding in the evidence store is caught" 1 "FINDING guessing .remember/"
    mv "$zg" "$T/zg-away"
    assert "C6 a store whose parent really does not exist is absent, not an error" 0 "VERDICT HOLDS"
    ln -s "$T/zg-away" "$zg"
    assert "M28b a store behind a working parent symlink is still scanned" 1 "FINDING guessing .remember/"
    rm "$zg"; ln -s "$T/no-such-target" "$zg"
    assert "M29 a dangling symlink as parent of the store is rc 2" 2 "evidence store cannot be reached.*broken symlink"
    rm "$zg"; echo x >"$zg"
    assert "M30 a file in place of the parent of the store is rc 2" 2 "evidence store cannot be reached"
    rm "$zg"; mv "$T/zg-away" "$zg"
    if [ "$(id -u)" -ne 0 ]; then
        chmod 000 "$zg"; assert "M31 a mode 000 parent of the store is rc 2" 2 "evidence store cannot be reached"; chmod 700 "$zg"
    fi
    rm "$ev/s/bad.txt"
    if [ "$(id -u)" -ne 0 ]; then
        chmod 000 "$ev/s"; assert "M24 an evidence directory that cannot be listed is rc 2" 2 "record directory under"; chmod 700 "$ev/s"
        mkdir "$T/repo/docs/zero-gap/shut"; chmod 000 "$T/repo/docs/zero-gap/shut"
        assert "M25 a record directory git cannot open is rc 2" 2 "git could not list"; rmdir "$T/repo/docs/zero-gap/shut"
        chmod 000 "$ev/s/a.txt"; assert "M26 an unreadable record is rc 2" 2 "not read (unreadable)"
        echo "It broke because it was probably the cache." >"$T/repo/docs/zero-gap/bad.md"
        assert "M27 a finding outranks an unread record (rc 1)" 1 "FINDING guessing"; rm "$T/repo/docs/zero-gap/bad.md"
    fi
    rm -rf "$T/repo/.remember" "$T/repo/.gitignore"
    truncate -s 65M "$T/priv/big.txt"
    assert "M10 a private source over the size limit is rc 2" 2 "private: 1 private source.*over 64 MiB"
    rm "$T/priv/big.txt"
    ln -s "$T/repo/docs/zero-gap/control.md" "$T/priv/link.txt"
    assert "M11 a symlink leaving the private root is rc 2" 2 "private: 1 private source.*symlink"
    rm "$T/priv/link.txt"
    if [ "$(id -u)" -ne 0 ]; then
        echo "secret words" >"$T/priv/locked.txt"; chmod 000 "$T/priv/locked.txt"
        assert "M12 an unreadable private file is rc 2" 2 "private: 1 private source.*unreadable"
        rm -f "$T/priv/locked.txt"; mkdir -m 000 "$T/priv/shut"
        assert "M12b an unreadable private directory is rc 2" 2 "private: 1 private source.*unreadable"
        rmdir "$T/priv/shut"
    else echo "  SKIP M12 running as root: mode 000 does not stop reads"; undet=1; fi
    # PDF sources are read through pdftotext
    mkpdf() { # $1 file, $2 text (empty = a page with no text layer)
        python3 -I - "$1" "$2" <<'PY'
import sys
st=("BT /F1 9 Tf 20 100 Td (%s) Tj ET" % sys.argv[2]).encode() if sys.argv[2] else b"0 0 m 9 9 l S"
objs=[b"<</Type/Catalog/Pages 2 0 R>>",b"<</Type/Pages/Kids[3 0 R]/Count 1>>",
 b"<</Type/Page/Parent 2 0 R/MediaBox[0 0 600 200]/Contents 4 0 R/Resources<</Font<</F1 5 0 R>>>>>>",
 b"<</Length %d>>stream\n%s\nendstream"%(len(st),st),b"<</Type/Font/Subtype/Type1/BaseFont/Helvetica>>"]
b=b"%PDF-1.4\n%\0\xff\n"; off=[]   # NUL: binary, as real PDFs are
for i,o in enumerate(objs,1): off.append(len(b)); b+=b"%d 0 obj%s endobj\n"%(i,o)
x=len(b); b+=b"xref\n0 6\n0000000000 65535 f \n"+b"".join(b"%010d 00000 n \n"%o for o in off)
open(sys.argv[1],"wb").write(b+b"trailer<</Size 6/Root 1 0 R>>\nstartxref\n%d\n%%%%EOF\n"%x)
PY
    }
    if command -v pdftotext >/dev/null 2>&1; then
        mkpdf "$T/priv/notes.pdf" "nine velvet compasses argued softly under the copper staircase until dawn"
        assert "C3 a readable PDF private source does not block a clean corpus" 0 "VERDICT HOLDS"
        echo "Noted: nine velvet compasses argued softly under the copper staircase until dawn." >"$T/repo/docs/zero-gap/bad-pdf.md"
        assert "M13 text quoted from a private PDF is caught" 1 "FINDING private docs/zero-gap/bad-pdf.md:1"
        rm "$T/repo/docs/zero-gap/bad-pdf.md"
        mkpdf "$T/priv/notes.pdf" ""
        assert "M14 a PDF page with no text layer is rc 2" 2 "private: 1 private source.*pdf"
        rm "$T/priv/notes.pdf"
    else echo "  SKIP C3/M13/M14 pdftotext missing"; undet=1; fi
    # a mistyped scope next to a good one
    o=$(run_scan "$T/repo" "$T/priv" docs/zero-gap specs/010-TYPO 2>&1); rc=$?
    if [ "$rc" -eq 2 ] && printf '%s\n' "$o" | grep -q "COULD-NOT-INSPECT scope specs/010-TYPO"; then echo "  ok   M15 a scope that matches no record is rc 2 even beside a good scope"; else echo "  FAIL M15 rc=$rc"; fails=$((fails+1)); fi
    # fixture corpus directory is excluded from the scan population
    mkdir -p "$T/repo/_tests/fixtures/zero-gap/x"
    echo "It broke because it was probably the cache." >"$T/repo/_tests/fixtures/zero-gap/x/planted.md"
    assert "C2 the planted-defect corpus itself is out of scope" 0 "VERDICT HOLDS"
    # empty population => rc 2
    o=$(run_scan "$T/repo" "$T/priv" nothing/here 2>&1); rc=$?
    if [ "$rc" -eq 2 ]; then echo "  ok   M7 empty population is rc 2"; else echo "  FAIL M7 empty population rc=$rc"; fails=$((fails+1)); fi
    # not a git repo => rc 2
    o=$(run_scan "$T/priv" "$T/priv" 2>&1); rc=$?
    if [ "$rc" -eq 2 ]; then echo "  ok   M8 non-repo root is rc 2"; else echo "  FAIL M8 rc=$rc"; fails=$((fails+1)); fi
    if [ "$fails" -gt 0 ]; then echo "prove-failure: $fails case(s) failed"; return 1; fi
    if [ "$undet" -ne 0 ]; then echo "prove-failure: some cases could not run (see SKIP)"; return 2; fi
    echo "prove-failure: all cases passed"; return 0
}

if [ "$PROVE" -eq 1 ]; then prove_failure; exit $?; fi

if [ -z "$ROOT" ]; then ROOT=$(cd "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd); fi
if [ ! -d "$ROOT" ]; then echo "COULD-NOT-INSPECT root absent:$ROOT"; echo "INSPECTED 0"; echo "VERDICT UNDETERMINED (rc 2)"; exit 2; fi
ROOT=$(cd "$ROOT" && pwd)
if [ -z "$PRIVATE" ] && [ -d "$ROOT/workshop/chapters" ]; then PRIVATE="$ROOT/workshop/chapters"; fi
run_scan "$ROOT" "$PRIVATE" "${SCOPES[@]}"
exit $?
