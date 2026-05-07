# Example Run: AI and Creative Labor on LinkedIn

This walkthrough shows what a complete GreatRA run looks like, from idea to paper.

---

## Invocation

```
/greatra
```

> **User:** I want to study whether AI image tools (like GPT-image-2) are displacing
> creative workers in the LinkedIn job market — specifically whether creative job
> postings have declined relative to non-creative ones after the release.

> **Claude:** Got it. You want to study whether AI image generation tools are
> displacing creative workers, using LinkedIn job posting data as the outcome.
> Creating run `20260507-1430-ai-creative-labor-linkedin/`.

---

## Stage 0 · Data Inventory

Claude scans the local data directory and queries configured cloud tables.

```
✓ Stage 0 complete — found 1 cloud table (ods_linkedin_job_category_info,
  N≈50k rows, 2022–2024), 0 local files. Confirmed: job_category_id is join key.
```

**`00_data_inventory.md` excerpt:**
```
## Cloud Sources
- Table: dteam_dw_dev.ods_linkedin_job_category_info
  Fields: job_category_id, job_category_name, creative_flag, post_date, ...
  Partition: pt (daily), latest: 20240601
  Estimated rows: ~50,000

## Identified Identifiers
- job_category_id: primary key, consistent across partitions
- No local data configured for this run
```

---

## Stage 1 · Data Assembly

Single table, no merge needed. Claude pulls the full sample and produces
`raw_merged.dta`.

```
★ CP1 (Data Assembly):
Please review 01_data_assembly.md.
Reply: [Accept, continue] / [Adjust sample definition] / [Other feedback]
```

> **User:** Accept, continue.

Claude appends `## User Feedback` to `01_data_assembly.md` and proceeds.

---

## Stage 2 · Literature Review + Research Design

**Step 2a — RQ candidates:**

Claude proposes three options:

> 1. **Displacement hypothesis**: Creative job postings decline post GPT-image-2
>    relative to non-creative baseline (OLS with job category and time FEs)
> 2. **Substitution heterogeneity**: Effect varies by creative sub-type — visual
>    tasks (photo/video) hit harder than writing or music
> 3. **Convening hypothesis (Thompson)**: Creative postings increase as firms
>    need humans to curate and direct AI output

> **User:** Let's go with option 1 as main, option 2 as mechanism.

**Step 2b — Systematic literature review:**

Claude queries NotebookLM across 4 dimensions and synthesizes in
`refs/literature_synthesis.md`. Key entries:

| Dimension | Key finding |
|-----------|-------------|
| Constructs | "Creative labor" defined as tasks with originality requirement (Amabile 1983); AI substitutability depends on task codifiability (Autor 2003) |
| Measures | creative_flag dummy (O*NET keyword matching); sub-type via job_category_name text classification |
| Methods | OLS with two-way FE (job category + time); event study around release date |
| Gaps | No prior work on AI image tools specifically; LinkedIn job posting data underused |

```
★ CP2 (Research Design):
Please review 02_research_design.md and refs/literature_synthesis.md.
Reply: [Accept, continue] / [Measure X needs adjustment] / [Other feedback]
```

> **User:** Accept. The O*NET keyword approach for creative_flag is fine as a first pass.

---

## Stage 3 · Identification Strategy

Claude identifies a natural experiment: GPT-image-2 released 2026-04-23.
Designs a difference-in-differences: creative vs. non-creative × pre/post.

```
★ CP3 (Identification Strategy):
Please review 03_id_strategy.md.
Reply: [Accept, continue] / [Suggest changes]
```

> **User:** Accept.

---

## Stage 4 · Variable Construction

Claude uses both tools:
- **Stata**: panel cleaning, job_category FE encoding, descriptive stats
- **Python**: BERT cosine similarity to classify creative sub-types from
  `job_category_name` text

```
✓ Stage 4 complete — N=3,422, creative=18.3%, mean post_count=12.4 (sd=8.1)
```

**`04_variables.md` excerpt:**
```
| Variable | Definition | Tool | Mean | SD | N |
|----------|-----------|------|------|-----|---|
| post_count | Monthly job postings per category | Stata | 12.4 | 8.1 | 3422 |
| creative | 1 if O*NET keyword match ≥0.6 | Python (BERT) | 0.183 | 0.387 | 3422 |
| post_gptimage2 | 1 if date ≥ 2026-04-23 | Stata | 0.241 | 0.428 | 3422 |
```

---

## Stage 5 · Main Regression + Diagnostic Loop

**Initial spec (s01):**
```stata
reghdfe post_count c.creative##c.post_gptimage2 ctrls, ///
  absorb(i.job_category_id i.yearmonth) cluster(job_category_id)
```
Result: coef = −1.2, se = 0.8, p = 0.14. Not significant.

**Diagnostic Memo · Round 1:**
```
Current result: coef = −1.2, se = 0.8, p = 0.14
Deviation: Expected significant negative effect; result noisy.

Possible causes:
1. Measurement: post_count conflates new postings with renewals. Log transform
   may help with right skew.
2. Sample: Only 60 days post-release; effect may not have materialized yet.
3. Specification: job_category FE absorbs too much variation; try firm-level.
4. True null: Effect may be lagged or nonexistent at category level.

Suggested steps:
- Step 1: Take log(post_count+1) — reduces skew, aligns with labor econ convention
- Step 2: Restrict to 30 days either side of release for cleaner window

Awaiting confirmation.
```

> **User:** Try step 1 first.

**Spec s02:**
```stata
reghdfe log_post c.creative##c.post_gptimage2 ctrls, ///
  absorb(i.job_category_id i.yearmonth) cluster(job_category_id)
```
Result: coef = −0.094, se = 0.038, p = 0.015. Significant at 5%.

```
★ CP4 (Main Regression):
Please review tables/T1_main.csv and 05_main_regression.md (spec log: 2 specs).
Reply: [Accept, proceed to Stage 6] / [Go back to Stage 4] / [Other feedback]
```

> **User:** Accept.

---

## Stage 6 · Supplementary Analysis

**Causal ID (DID event study):**
Event study around GPT-image-2 release date; parallel trends confirmed
(pre-period coefficients jointly insignificant, p=0.43).

**Mechanism (sub-type heterogeneity):**
Photo/video sub-type: coef = −0.187 (p=0.002); writing sub-type: coef = −0.031
(p=0.41). Visual tasks drive the main result.

**Heterogeneity:**
Effect concentrated in smaller firms (< 500 employees); large firms show
no significant change.

**Robustness:**
- Alternative creative_flag threshold (0.5 vs 0.6): similar results
- Excluding platform/tech sector: coefficients stable
- Different clustering (industry level): SE slightly larger, still significant

```
✓ Stage 6 complete — 4 do-files, 4 tables, 2 figures
```

---

## Stage 7 · Writing

Claude proposes chapter structure (user approves):
Introduction / Related Literature / Data & Sample / Empirical Strategy /
Main Results / Mechanism Analysis / Heterogeneity / Robustness / Conclusion

`final/paper.md` excerpt (Introduction):
```markdown
# The Dark Forest of Creativity: AI Image Tools and Creative Labor Demand

## 1. Introduction

The release of GPT-image-2 in April 2026 marked a step-change in AI image
generation capability. This paper examines whether this development reduced
employer demand for human creative workers, using LinkedIn job posting data
as a high-frequency outcome measure...

[Main finding] We find that creative job categories experienced a 9.4%
decline in monthly postings relative to non-creative categories following
the GPT-image-2 release (p=0.015), with the effect concentrated in
visual sub-tasks...
```

```
★ CP5 (Paper Draft):
Please review final/paper.md and 07_paper_draft.md.
Reply: [Accept, proceed to archive] / [Revision requests]
```

> **User:** Accept with minor edits — I'll polish the discussion section myself.

---

## Stage 8 · Archive

Deleted: `raw_merged.dta`, `cleaned.dta`
Kept: `final_sample.dta`, all do-files, scripts, tables, figures, logs, paper.md

Run directory is now self-contained and reproducible from `final_sample.dta`.

---

## Final Output Structure

```
20260507-1430-ai-creative-labor-linkedin/
├── final/
│   ├── paper.md            ← 6,200 words, 6 sections, 4 tables, 2 figures
│   └── paper_tables.tex    ← LaTeX-ready regression tables
├── tables/
│   ├── T1_main.csv + .tex
│   ├── T2_event_study.csv + .tex
│   ├── T3_mechanism.csv + .tex
│   └── T4_robust.csv + .tex
├── figures/
│   ├── F1_event_study.png
│   └── F2_heterogeneity.png
├── dofiles/           (05 Stata do-files, fully reproducible)
├── scripts/           (1 Python script for BERT classification)
└── refs/
    ├── literature_synthesis.md
    └── bibliography.bib
```

Total run time: ~3 hours (including 2 diagnostic rounds and CP discussions).
