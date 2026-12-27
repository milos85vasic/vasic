# Operator decision: how the root carriers inherit the constitution (VSC-499)

| Field | Value |
|---|---|
| Date | 2026-12-27 |
| **Revision** | 1 |
| Decision source | Operator, interactive answers of 2026-12-27 |
| Anchors | §11.4.35, §11.4.157, §11.4.6 |
| Item | VSC-499 (Roadmap: VSC-436) |

## Decision

1. The operator first answered "Expand them", then, shown the context cost of loading the full carriers (about 740-810 KB
   each, roughly 187k tokens per session against about 165 KB today), chose option (c): keep the pointer form and link the
   full files.
2. Measured: repointing the `> Base agent rules:` line of the four root carriers at
   `submodules/constitution/carriers/full/<X>.full.md` makes `consumer_mode.sh check` exit 1. The check rejects a text pointer
   aimed at the full files.
3. The operator then chose "keep the line, add the full-file path". The `> Base agent rules:` line stays unchanged, and the
   four full-file paths are added as plain text (not an import) in the shared region of CLAUDE.md, AGENTS.md, QWEN.md and
   GEMINI.md, identical in all four (lockstep, §11.4.157).

## What stays open

VSC-499 stays OPEN. On the day upstream makes the root carriers thin, the pointer form will no longer satisfy
`consumer_mode.sh check`. Until a new decision is recorded, read `config/carrier_forms.tsv` before every pin bump of
`submodules/constitution` and stop if a carrier is no longer full.
