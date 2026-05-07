# GreatRA — Empirical Research Pipeline

> **G**reat **R**esearch **A**utomation — from a rough idea to a structured paper draft.

GreatRA is a Claude Code skill that drives a complete empirical research workflow:
data inventory → systematic literature review → variable construction (Stata + Python) →
regression diagnostics → causal/mechanism/heterogeneity analysis → paper draft.

Each run produces a fully auditable research trail: decision logs, do-files, scripts,
regression tables (CSV + LaTeX), figures, and a structured English `paper.md`.

---

## Prerequisites

Install these before using GreatRA:

| Tool | Required? | Install |
|------|-----------|---------|
| [Claude Code](https://claude.ai/code) | **Yes** | See link |
| [Stata 17+](https://www.stata.com) + [stata-mcp](https://github.com/hankharbor/stata-mcp) | Recommended | See links |
| [stata skill](https://github.com/your-org/stata-skill) | Recommended | See Install section |
| Python 3.9+ | Optional | `winget install Python.Python.3` (Windows) / `brew install python` (Mac) |
| [notebooklm skill](https://notebooklm.google.com) | Optional | See Install section |
| Any database MCP | Optional | db-gateway, BigQuery MCP, Postgres MCP, etc. |

GreatRA works with whatever subset of tools you have — missing tools are noted in the
run log and those steps are skipped or adapted.

---

## Installation

### Option A — Copy skill file (any OS)

```bash
# Mac / Linux
mkdir -p ~/.claude/plugins/skills/greatra
cp greatra.md ~/.claude/plugins/skills/greatra/greatra.md

# Windows (PowerShell)
New-Item -ItemType Directory -Force "$env:USERPROFILE\.claude\plugins\skills\greatra"
Copy-Item greatra.md "$env:USERPROFILE\.claude\plugins\skills\greatra\greatra.md"
```

### Option B — Run install script

```bash
# Mac / Linux
bash install.sh

# Windows (PowerShell, run as Administrator if needed)
.\install.bat
```

### Verify installation

Start Claude Code in any project directory, then type:

```
/greatra
```

If the skill is installed correctly, Claude will either start the one-time onboarding
(first run) or prompt you for a research idea (subsequent runs).

---

## First Run — Onboarding

The first time you invoke `/greatra`, Claude asks four questions:

1. **Output directory** — where to save run results (e.g. `~/Desktop/research-results`)
2. **Local data directory** — path to raw datasets, or "no" if cloud-only
3. **Available tools** — which of: stata-mcp, Python, database MCP, notebooklm skill
4. **Log language** — English or Chinese (中文) for decision logs

Answers are saved to `~/.claude/greatra/config.json`. You won't be asked again.

To reset onboarding, delete that file:
```bash
rm ~/.claude/greatra/config.json          # Mac / Linux
del %USERPROFILE%\.claude\greatra\config.json   # Windows
```

---

## Usage

```
/greatra
```

Then give Claude a research idea in plain language. Examples:

> "I want to study whether AI adoption affects creative job postings on LinkedIn."

> "Does corporate political connections affect bid-winning rates in Chinese government procurement?"

> "How did the 2023 ChatGPT release change skill demand in job postings?"

Claude will confirm its understanding, create a timestamped run directory, and drive
the full 9-stage pipeline with checkpoints at key decisions.

---

## What You Get

```
research-results/
└── 20260507-1430-ai-creative-labor/
    ├── 00_data_inventory.md          Stage 0: data sources + join keys
    ├── 01_data_assembly.md           Stage 1: merge strategy + match stats
    ├── 02_research_design.md         Stage 2: RQ + measure plan + literature
    ├── 03_id_strategy.md             Stage 3/6: identification strategy
    ├── 04_variables.md               Stage 4: variable definitions + descriptives
    ├── 05_main_regression.md         Stage 5: spec iteration log + diagnostics
    ├── 06_supplementary.md           Stage 6: causal / mechanism / heterogeneity
    ├── 07_paper_draft.md             Stage 7: writing decisions log
    ├── README.md                     Stage 8: reproduction guide
    ├── dofiles/                      All Stata do-files (reproducible)
    ├── scripts/                      Python scripts (if used)
    ├── tables/                       T*.csv + T*.tex (LaTeX booktabs)
    ├── figures/                      F*.png (Stata coefplot)
    ├── refs/                         literature_synthesis.md + bibliography.bib
    ├── logs/                         Stata logs + SQL query log
    └── final/
        ├── paper.md                  ← Main deliverable (English)
        └── paper_tables.tex          ← All regression tables compiled
```

`paper.md` is a structured writing scaffold — not a submission draft. It faithfully
presents all empirical results so you can edit and refine from a solid foundation.

---

## The 9-Stage Workflow

| Stage | Name | What happens | Checkpoint |
|-------|------|-------------|-----------|
| 0 | Data Inventory | Scans local dir + cloud tables; you confirm join keys | — |
| 1 | Data Assembly | Merge or fuzzy-match datasets | **★ CP1** |
| 2 | Lit Review + Design | 4-dimension literature synthesis; RQ + measure plan | **★ CP2** |
| 3 | ID Strategy | Design causal identification (if natural experiment found) | **★ CP3** (conditional) |
| 4 | Variable Construction | Stata + Python as needed; saves `final_sample.dta` | — |
| 5 | Main Regression | Structured diagnostic loop with theoretical rationale per spec | **★ CP4** |
| 6 | Causal → Mechanism → Heterogeneity → Robustness | Full supplementary analysis | — |
| 7 | Writing | Flexible chapter structure, confirmed before drafting | **★ CP5** |
| 8 | Archive | Delete intermediate data; keep all code + results; write README | — |

At each checkpoint (★), Claude pauses, shows you the relevant files, and waits for
your reply before continuing. You can also provide feedback to loop back to any
earlier stage.

### The Diagnostic Loop (Stage 5)

Rather than blindly iterating specifications, GreatRA requires Claude to produce a
structured **Diagnostic Memo** before each adjustment:
- Current result vs. expectation
- Ranked list of possible causes (each with reasoning)
- Proposed next steps (each with economic/theoretical rationale)

You confirm before Claude acts. Every spec is logged with `diagnostic_basis` and
`theoretical_rationale` — the full iteration history is preserved, never overwritten.

---

## Session Recovery

If a session is interrupted mid-run, simply invoke `/greatra` again in a new session.
Claude reads the run directory's file state and resumes from exactly where you left off.

---

## Example Run

See [`examples/example-run.md`](examples/example-run.md) for a walkthrough of a
complete run from idea to `paper.md`.

---

## Data Sources

GreatRA works with any combination of:

- **Local files** — CSV, DTA, XLSX in your configured local data directory
- **Cloud databases** — any MCP-connected database (db-gateway, BigQuery, Postgres,
  Snowflake, etc.); configure during onboarding
- **Both** — Claude handles cross-environment merges (exports cloud sample → Python
  fuzzy match → imports to Stata)

---

## Contributors

GreatRA is co-developed by:

- [@ZhixinLi0429](https://github.com/ZhixinLi0429)
- [@hucan972](https://github.com/hucan972)

---

## Contributing

Issues and pull requests welcome. See the [full pipeline specification](greatra.md)
for the authoritative design reference.

---

## License

MIT
