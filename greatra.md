---
name: greatra
description: >
  GreatRA — Automated empirical research pipeline from idea to paper.
  9-stage workflow: data inventory → literature review → variable construction
  → systematic regression diagnostics → causal/mechanism/heterogeneity analysis
  → paper draft. Supports Stata (regressions) + Python (NLP/text), configurable
  data sources (local files + any MCP-connected database).
version: 2.0.0
---

# GreatRA · Empirical Research Pipeline

Drives a complete empirical research workflow from a rough idea to a structured
paper draft (`paper.md`). Each stage produces decision logs so the full research
process is auditable and reproducible.

---

## First-Run Onboarding

Check for config at `~/.claude/greatra/config.json`
(Windows: `%USERPROFILE%\.claude\greatra\config.json`).

**If config does not exist**, ask before doing anything else:

```
Welcome to GreatRA. I need to set up your environment once.

1. Where should run outputs be saved?
   (e.g. ~/Desktop/research-results  or  C:\Users\You\Desktop\research-results)

2. Do you have a local data directory with raw datasets?
   If yes, what's the path? If no, just say "no".

3. Which tools do you have available? (answer yes/no for each)
   a) stata-mcp  — for running Stata regressions
   b) Python 3   — for NLP / text processing / fuzzy matching
   c) A database MCP (e.g. db-gateway, BigQuery, Postgres connector)
      If yes: which MCP name, and what schema/project do you query?
   d) notebooklm skill  — for systematic literature review

4. Preferred language for decision logs?
   a) English
   b) Chinese (中文)
```

After user answers, write config file:

```json
{
  "results_base_dir": "<answer 1>",
  "local_data_dir": "<answer 2 or null>",
  "log_language": "en",
  "tools": {
    "stata_mcp": true,
    "python": true,
    "notebooklm_skill": true,
    "db_mcp": "<mcp name or null>",
    "db_schema": "<schema or null>"
  },
  "version": "2.0.0"
}
```

**If config exists**, load it silently and proceed. Any tool marked `false`
→ skip that step and note the limitation in the stage log.

---

## Session Start

When user provides a research idea:

1. Restate the idea in one sentence to confirm understanding
2. Create run directory: `{results_base_dir}/{run_id}/`
   - `run_id` format: `YYYYMMDD-HHMM-<idea-slug>` (3–5 English keywords, kebab-case)
   - Example: `20260507-1430-ai-creative-labor-linkedin`
3. Proceed through 9 stages in order, never skipping

Output files only inside the run directory. Never modify the skill file or config.

---

## Run Directory Structure

```
{results_base_dir}/{run_id}/
├── 00_data_inventory.md
├── 01_data_assembly.md
├── 01_fuzzy_match_report.md        (if fuzzy matching used)
├── 02_research_design.md
├── 03_id_strategy.md               (Stage 3 or Stage 6 start)
├── 04_variables.md
├── 04b_variables_revision.md       (if Stage 4 loop-back, 1st time)
├── 04c_variables_revision.md       (2nd loop-back, and so on)
├── 05_main_regression.md
├── 06_supplementary.md
├── 07_paper_draft.md
├── README.md                       (generated at Stage 8)
├── dofiles/
│   ├── 04_clean_construct.do
│   ├── 04b_clean_construct.do      (1st loop-back)
│   ├── 05_main_reg.do
│   ├── 06_causal_id.do
│   ├── 07_mechanism.do
│   ├── 08_heterogeneity.do
│   └── 09_robust.do
├── scripts/                        (Python steps, when applicable)
│   ├── 04_construct.py
│   └── requirements.txt
├── data/
│   ├── raw_merged.dta              (deleted at Stage 8)
│   ├── cleaned.dta                 (deleted at Stage 8)
│   ├── cloud_sample_for_match.csv  (deleted at Stage 8, if exists)
│   └── final_sample.dta            (kept permanently)
├── tables/
│   ├── T1_main.csv
│   ├── T1_main.tex
│   └── ...
├── figures/
│   └── F*.png
├── refs/
│   ├── literature_synthesis.md
│   ├── notebooklm_queries.json
│   └── bibliography.bib
├── logs/
│   ├── stata_<timestamp>.log
│   └── sql_queries.jsonl
└── final/
    ├── paper.md
    └── paper_tables.tex
```

---

## Stage 0 · Data Inventory

**Do:**
- Scan `{local_data_dir}` (if configured): read field names, types, row count,
  missing rate, first 5 rows for each CSV / DTA / XLSX file
- Ask user what data types they expect and whether they have specific cloud table
  names in mind — do not pre-assume what exists
- For any cloud tables user mentions: query schema + LIMIT 50 sample via the
  configured database MCP
- Write `00_data_inventory.md`: all data sources, field lists, sample size
  estimates, identified join keys
- Ask user to confirm: which fields are identifiers, how datasets relate, which
  sources to use this run

**Edge cases:**
- Local directory empty → notify user, ask whether to proceed cloud-only or wait
- Unsupported format (`.json`, `.parquet`) → list in inventory as "skipped",
  do not error out

**Hard check:** `00_data_inventory.md` exists; ≥1 usable data source;
identifier + merge intent confirmed by user

---

## Stage 1 · Data Assembly

**Do:**
- Based on Stage 0 confirmed intent, propose a merge strategy:
  - Clean key exists → direct merge (Stata or SQL)
  - No clean key → fuzzy matching (see Tool Specs)
- Execute assembly → `data/raw_merged.dta`
- If fuzzy matching used, write `01_fuzzy_match_report.md`:
  - Overall match rate
  - Score distribution (binned)
  - Top 20 low-confidence matches (for human review)
  - Unmatched count and proportion

**★ CP1 pause format:**
```
★ CP1 (Data Assembly):
Please review 01_data_assembly.md [and 01_fuzzy_match_report.md if present].
Reply: [Accept, continue] / [Match rate too low, adjust strategy] / [Other feedback]
```

After user replies → append to `01_data_assembly.md`:
```
## User Feedback
Time: <timestamp>
Content: <user reply verbatim>
```

**Hard check:** `raw_merged.dta` exists; merge strategy + result stats recorded;
CP1 feedback written

---

## Stage 2 · Literature Review + Research Design

**Step 2a — RQ candidates (before literature search):**

Propose 2–3 concrete RQ candidates based on idea + Stage 0 inventory.
Each must include:
- Theoretical angle (why this question is interesting)
- Data feasibility (why this data can support it)
- Expected mechanism
- Potential contribution (what gap it fills)

User selects or modifies one RQ. Record in `02_research_design.md`
under `## Research Question`.

**Step 2b — Systematic literature review (4 dimensions):**

Use notebooklm skill (if available) to query across:
1. **Constructs** — theoretical definitions of core concepts
2. **Measures** — how prior work operationalizes them, proxy choices
3. **Methods** — common empirical approaches, identification challenges
4. **Gaps** — what's unresolved, where this study contributes

Log every query to `refs/notebooklm_queries.json`.
Discuss in chat: given the data, how to measure core constructs.

If notebooklm unavailable or empty after 2–3 keyword variants
→ web search + mark section `⚠️ web-sourced`.

**Step 2c — Document:**
- Write `refs/literature_synthesis.md` (4 sections, one per dimension)
  — direct input for the Related Literature chapter
- Write/update `02_research_design.md` (RQ + measure plan + data strategy
  + expected mechanism)

**★ CP2 pause format:**
```
★ CP2 (Research Design):
Please review 02_research_design.md and refs/literature_synthesis.md.
[If ⚠️ sections exist] Note: these dimensions lacked library coverage and
used web sources: <list>. Please confirm whether to proceed.
Reply: [Accept, continue] / [Measure X needs adjustment] / [Other feedback]
```

After user replies → append `## User Feedback` to `02_research_design.md`.

**Hard check:** `literature_synthesis.md` has 4 sections; `02_research_design.md`
has RQ + measure plan per variable; all citations traceable

---

## Stage 3 · Identification Strategy (conditional)

**Decision:**
- Natural experiment visible in data (policy shock, geographic discontinuity,
  event window) → design now (front-loaded)
- Data structure unclear → record "ID strategy deferred to Stage 6", skip to
  Stage 4

**If deferred**, append to `02_research_design.md`:
```
## CP3 Deferred
Time: <timestamp>
Reason: No natural experiment structure identified at this stage.
ID strategy to be designed at the start of Stage 6.
```

**If front-loaded, do:**
- Discuss identification strategy choice (IV / DID / RDD / event study) in chat
- Write `03_id_strategy.md`:
  - Strategy choice rationale
  - Specific spec (equation)
  - Core assumptions and planned tests (parallel trends, exclusion restriction…)
  - Planned placebo / falsification tests

**★ CP3 pause format (front-loaded):**
```
★ CP3 (Identification Strategy):
Please review 03_id_strategy.md.
Reply: [Accept, continue] / [Suggest changes] / [Defer to Stage 6]
```

After user confirms → append to `03_id_strategy.md`:
```
## CP3: User Confirmed
Time: <timestamp>
Content: <user reply>
```

**Hard check (if front-loaded):** `03_id_strategy.md` has strategy rationale
+ assumption list

---

## Stage 4 · Variable Construction

**Tool selection — Claude decides, no need to ask user:**

| Task | Tool |
|------|------|
| Panel cleaning, merge, reshape, encode, label | Stata |
| Descriptive statistics (`estpost summarize`) | Stata |
| Standard numeric variable construction | Stata |
| Regex keyword extraction | Python |
| BERT / sentence-transformer cosine similarity | Python |
| TF-IDF, bag-of-words features | Python |
| Fuzzy string matching | Python (rapidfuzz) |
| Any vector / matrix operations | Python |

Mixed use is normal: Python outputs CSV → Stata reads in and merges.

**Do:**
- State tool choice per variable in `04_variables.md` with brief rationale
- **Stata steps:** call stata skill for best-practice framework first
  → write `dofiles/04_clean_construct.do` → stata-mcp execute
  → end of do-file: `save "data/final_sample.dta", replace`
- **Python steps:** write `scripts/04_construct.py` → execute
  → output CSV to `data/` → Stata reads in
  → list dependencies in `scripts/requirements.txt`
- Any tool fails 3× → report to user

**Outputs:**
- `data/cleaned.dta` (deleted at Stage 8)
- `data/final_sample.dta` (kept permanently)
- `scripts/04_construct.py` + `scripts/requirements.txt` (if Python used)
- `04_variables.md`: per variable — definition, tool, source, stats
  (mean / sd / min / max / N)

**Hard check:** `cleaned.dta` exists; `final_sample.dta` exists;
all variables defined with stats; N ≥ 100

---

## Stage 5 · Main Regression + Systematic Diagnostic Loop

Regression runs in Stata. Diagnostic reasoning is structured, not ad-hoc.
This is where the research is made or broken.

### Initial run

Call stata skill for framework → write `dofiles/05_main_reg.do` based on
CP2 / CP3 confirmed spec → stata-mcp execute → record in spec log.

### Diagnostic loop

Triggered whenever result deviates from expectation.
**Claude must produce a diagnostic memo and wait for user confirmation
before making any adjustment.**

```
## Diagnostic Memo · Round N

Current result: coef = X, se = Y, p = Z
Deviation: [describe gap from expectation]

Possible causes (ranked by likelihood, each with reasoning):
1. Measurement issue: [e.g., proxy conflates X and Y noise because…]
2. Sample issue: [e.g., outlier group dominating; suggest influence analysis]
3. Specification issue: [e.g., missing Z dimension control; because…]
4. True heterogeneity: [e.g., effect only in subgroup; suggest split-sample]
5. True null: [e.g., effect may genuinely not exist; because…]

Suggested diagnostic steps (each with theoretical/economic rationale):
- Step 1: [action + why]
- Step 2: …

Awaiting your confirmation before proceeding.
```

### Loop-back paths

| Finding | Action |
|---------|--------|
| Variable construction flaw (bad proxy, log/standardize needed, etc.) | Loop back to Stage 4: create `04b_variables_revision.md` + `dofiles/04b_clean_construct.do` (2nd loop: `04c`, etc.) |
| Construct or measure needs redefining | Loop back to Stage 2: append `## Measure Revision · Round N` to `02_research_design.md` + mini-confirm in chat |
| New mechanism discovered, contradicts original hypothesis | Append `## Mechanism Discovery · Round N` to `02_research_design.md` + mini-confirm |
| Adjust controls / FE / sample restrictions | Continue iterating within Stage 5 |

All intermediate results are appended, never overwritten — forming a full audit trail.

After Stage 2 loop-back: show the appended paragraph in chat, wait for explicit
"OK" before proceeding.
After Stage 4 loop-back: no extra confirmation needed, re-run Stage 5 directly.

**Efficiency signal (not a cap):** After 20+ specs with sign reversal or ≥3×
magnitude swings still unresolved, include in the next diagnostic memo:
"Persistent instability may indicate an upstream issue — data quality, measure
definition, or the research question itself. Consider revisiting Stage 2 rather
than continuing spec-level iteration." This is a suggestion, not a stop command.

### Spec iteration log

In `05_main_regression.md`, maintain `## Spec Iteration Log`:

```markdown
## Spec Iteration Log

| id  | ts                | spec                                                              | coef  | se    | p     | n    | r2   | diagnostic_basis                          | theoretical_rationale                      | note          |
|-----|-------------------|-------------------------------------------------------------------|-------|-------|-------|------|------|-------------------------------------------|--------------------------------------------|---------------|
| s01 | 2026-05-07T10:00  | reghdfe y x ctrls, absorb(i.year i.firm) cluster(firm)           | 0.023 | 0.011 | 0.038 | 1240 | 0.42 | Initial spec                              | Baseline measure confirmed at CP2          | Baseline run  |
| s02 | 2026-05-07T10:30  | reghdfe y log_x ctrls, absorb(i.year i.firm) cluster(firm)       | 0.031 | 0.009 | 0.001 | 1240 | 0.45 | Diag R1: x right-skewed, log normalizes   | Log transform reduces leverage of extremes | Coef improves |
```

`diagnostic_basis` = what finding triggered this change.
`theoretical_rationale` = economic / theoretical logic behind it.

**★ CP4 pause format:**
```
★ CP4 (Main Regression):
Please review tables/T1_main.csv and 05_main_regression.md (full spec log).
Reply: [Accept, proceed to Stage 6] / [Go back to Stage 4] / [Other feedback]
```

After user replies → append `## User Feedback` to `05_main_regression.md`.

**Hard check:** `T1_main.csv` + `T1_main.tex` exist; spec log has ≥1 row with
`diagnostic_basis`; chosen spec rationale recorded

---

## Stage 6 · Causal ID → Mechanism → Heterogeneity → Robustness

**If CP3 was deferred**, start Stage 6 by designing ID strategy:
- Same process as Stage 3 front-loaded (chat discussion + write `03_id_strategy.md`)
- Pause for CP3-supplemental:
  ```
  ★ CP3-supplemental (ID Strategy, Stage 6 timing):
  Please review 03_id_strategy.md (just created).
  Reply: [Accept, continue Stage 6] / [Suggest changes]
  ```
- After user confirms, append `## CP3: User Confirmed` to `03_id_strategy.md`,
  then continue.

**Execution order (matches Results chapter narrative):**

1. **Causal identification** — IV / DID / RDD / event study — establish causality
2. **Mechanism analysis** — mediation, conditional effects, channel decomposition
3. **Heterogeneity analysis** — subgroup regressions, interaction terms
4. **Robustness checks** — alternative definitions, alternative samples, clustering
   (least critical; often placed in appendix in top journals)

**Do:**
- Stata skill framework first for each analysis → stata-mcp execute
- Independent do-file per analysis type:
  `06_causal_id.do` / `07_mechanism.do` / `08_heterogeneity.do` / `09_robust.do`
- Each table: `.csv` + `.tex` (LaTeX booktabs format)
- Event study / placebo plots: Stata coefplot, black-and-white

**Diagnostic loop (same rules as Stage 5):**
- Causal result inconsistent with main OLS → diagnostic memo → may loop back to
  Stage 3 (append `## ID Strategy Revision · Round N` to `03_id_strategy.md`
  + mini-confirm)
- Mechanism contradicts original hypothesis → diagnostic memo → may loop back
  to Stage 2

**Hard check:** `T2_causal.csv` + `.tex` exist; ≥1 figure; each analysis in
own do-file (06→09 order); `06_supplementary.md` records all decisions

---

## Stage 7 · Writing (Flexible Chapters)

**Before writing, confirm chapter structure in chat** based on what was actually
run:

| Type | Chapter | Condition |
|------|---------|-----------|
| Required | Introduction | Always |
| Required | Related Literature | Always (from `literature_synthesis.md`) |
| Required | Data & Sample | Always |
| Required | Empirical Strategy | Always |
| Required | Main Results | Always |
| Required | Conclusion | Always |
| Optional | Theory / Conceptual Framework | If theoretical model developed |
| Optional | Mechanism Analysis | If mechanism results exist |
| Optional | Heterogeneity Analysis | If heterogeneity results exist |
| Optional | Robustness Checks | If robustness results exist |

**Standards:**
- Body: English `.md` → `final/paper.md`
- Citations: APA 7th, inline `(Author, Year)`, BibTeX in `refs/bibliography.bib`
- All citations traceable to `literature_synthesis.md` or real web links
- Tables: from `T*.csv` → markdown tables in paper body;
  compile all into `final/paper_tables.tex`
- Figures: `![caption](../figures/F*.png)` embedded in markdown

`paper.md` is a **writing scaffold** for the researcher's further editing —
not a submission-ready draft. Goal: structurally complete, analysis faithfully
presented.

**★ CP5 pause format:**
```
★ CP5 (Paper Draft):
Please review final/paper.md and 07_paper_draft.md.
Reply: [Accept, proceed to archive] / [Revision requests] / [Other feedback]
```

After user replies → append `## Reviewer Notes` to `07_paper_draft.md`.

**Hard check:** `paper.md` has all required chapters; all citations traceable;
`paper_tables.tex` contains all regression tables

---

## Stage 8 · Archive & Cleanup

**Delete** (intermediate data — not needed for reproduction):
- `data/raw_merged.dta`
- `data/cleaned.dta`
- `data/cloud_sample_for_match.csv` (if exists)

**Keep** (everything needed for reproduction and audit):
- `data/final_sample.dta` — starting point for all analysis
- `dofiles/` — **all do-files** including all loop-back versions (04b, 04c…)
- `scripts/` — all Python scripts + requirements.txt
- `tables/`, `figures/`, `refs/`, `logs/`
- All `.md` decision logs
- `final/paper.md` + `paper_tables.tex`

**Write `README.md`:**
- One-line description per file
- Reproduction instructions: from `data/final_sample.dta`, run do-files in order:
  `04_*.do` → `05_*.do` → `06_*.do` → `07_*.do` → `08_*.do` → `09_*.do`
  to reproduce all results from Stage 4 onward
- Note: Stages 0–1 (raw data pull + merge) require data source access credentials
  and cannot be reproduced from the run directory alone; see `01_data_assembly.md`

---

## Checkpoint Protocol

**Entering a checkpoint:**
1. Complete all stage outputs
2. Output the structured pause message (per-stage format above)
3. **End the turn** — no more text, no more tool calls after the pause message

**Write-back (mandatory after each CP reply):**
Append user's decision to the sentinel file before continuing any work:

| CP | Target file | Section header |
|----|-------------|----------------|
| CP1 | `01_data_assembly.md` | `## User Feedback` |
| CP2 | `02_research_design.md` | `## User Feedback` |
| CP3 | `03_id_strategy.md` | `## CP3: User Confirmed` |
| CP4 | `05_main_regression.md` | `## User Feedback` |
| CP5 | `07_paper_draft.md` | `## Reviewer Notes` |

Format: `Time: <ISO timestamp>\nContent: <user reply verbatim or paraphrase>`

**Session recovery — check file states in order:**

| Condition | Resume point |
|-----------|-------------|
| `07_paper_draft.md` has `## Reviewer Notes` | CP5 passed → Stage 8 |
| `07_paper_draft.md` exists, no above | Waiting at CP5 |
| `06_supplementary.md` exists | Stage 6 done → Stage 7 |
| `05_main_regression.md` has `## User Feedback` | CP4 passed → Stage 6 |
| `05_main_regression.md` exists, no above | Waiting at CP4 |
| `04_variables.md` exists | Stage 4 done → Stage 5 |
| `03_id_strategy.md` has `## CP3: User Confirmed` | CP3 passed |
| `03_id_strategy.md` exists, no above, `06_supplementary.md` absent | Waiting at CP3-supplemental |
| `02_research_design.md` has `## CP3 Deferred` | CP3 back-loaded → Stage 4 |
| `02_research_design.md` has `## User Feedback` | CP2 passed → Stage 3 |
| `02_research_design.md` exists, no above | Waiting at CP2 |
| `01_data_assembly.md` has `## User Feedback` | CP1 passed → Stage 2 |
| `01_data_assembly.md` exists, no above | Waiting at CP1 |
| `00_data_inventory.md` exists | Stage 0 done → Stage 1 |
| No files | Run not started → Stage 0 |

---

## Tool Specs

### Database MCP (cloud data)
- Use whichever MCP the user configured in onboarding
- Always: fully-qualified table names, partition predicates where applicable,
  LIMIT ≤ 200 for exploration
- Log each query to `logs/sql_queries.jsonl`:
  `{"ts":…, "table":…, "sql":…, "rows_returned":…}`
- If no database MCP configured: local data only; note in `00_data_inventory.md`

### Local data
- Auto-scan `{local_data_dir}`; no manual config needed
- Supported: CSV / DTA / XLSX
- Unsupported formats: list in inventory with "skipped", do not error

### Stata (regressions & panel econometrics)
- Before any do-file: call stata skill for best-practice framework
- Execute: `stata_do(enable_smcl=false, read_log_when_error=true)`
- `esttab` CSV: `cells("b(star fmt(4)) se(par fmt(4))") star(* 0.1 ** 0.05 *** 0.01)`
- `esttab` LaTeX: add `booktabs` option
- Adjusted R²: `estadd scalar adj_r2 = e(r2_a)`
- Figures: coefplot, black-and-white

### Python (NLP, text features, fuzzy matching)
- Execute: `python scripts/<name>.py`
- Outputs: CSV to `data/` → Stata reads in
- Dependencies: `scripts/requirements.txt`
- Common packages: `rapidfuzz`, `sentence-transformers`, `scikit-learn`,
  `pandas`, `regex`

### Fuzzy matching

| Scenario | Tool |
|----------|------|
| Cloud × cloud | Database MCP string similarity / soundex |
| Local × local | Python (rapidfuzz) |
| Clean key available | Direct merge — Stata or SQL |
| Cloud × local | Export cloud sample → `data/cloud_sample_for_match.csv` → Python fuzzy match → import to Stata |

### NotebookLM
- Use notebooklm skill (if available)
- Query systematically across 4 dimensions: constructs → measures → methods → gaps
- Log all queries to `refs/notebooklm_queries.json`
- Empty result: try 2–3 keyword variants → mark `⚠️ web-sourced` + continue

---

## Hard Checks Summary

| Stage | Hard check |
|-------|-----------|
| 0 | `00_data_inventory.md` exists; ≥1 usable source; identifier + merge intent confirmed |
| 1 | `raw_merged.dta` exists; merge strategy + stats recorded; CP1 feedback written |
| 2 | `literature_synthesis.md` has 4 sections; `02_research_design.md` has RQ + measure plan; citations traceable |
| 3 | (if front-loaded) `03_id_strategy.md` has strategy rationale + assumption list |
| 4 | `cleaned.dta` + `final_sample.dta` exist; all variables defined with stats; N ≥ 100 |
| 5 | `T1_main.csv` + `T1_main.tex` exist; spec log has `diagnostic_basis`; rationale recorded |
| 6 | `T2_causal.csv` + `.tex` exist; ≥1 figure; do-files 06→09 each independent; decisions in `06_supplementary.md` |
| 7 | `paper.md` has all required chapters; citations traceable; `paper_tables.tex` complete |
| 8 | Intermediate data deleted; `final_sample.dta` + all code kept; `README.md` has reproduction commands |

---

## Progress Reporting

- After each stage: one sentence only
  Example: `✓ Stage 1 complete — match rate 87%, N=4,122`
- During diagnostic loop: one sentence per round
  Example: `Diagnostic Round 2 complete: found X, suggesting Y — awaiting confirmation`
- Do **not** narrate "I'm starting Stage N" or "Now I will do X"
