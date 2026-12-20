# Handoff: Dec 21 polish (Lani comments 1–23 + sync)

Branch: `polish/dec21` → merge to `main` and push.

## Task 1 — List of Figures / List of Tables

**What changed**

- `filters/short-captions.lua` (pre-quarto): first-sentence short titles → `fig-scap` on figure/table floats.
- `filters/table-list-entries.lua` (post-render): copy `fig-scap` to `caption.short` for Pandoc tables; split longtable heads so continuation pages use `\caption[]{}` (no duplicate LoT lines).
- `filters/table-float.lua` (post-render): optional `tbl-pos` non-breaking floats for Chapter 1 Table 1.1 only in practice.
- `_quarto.yml`: registers all three filters.
- **Figure 3.1** explicit short title: **source repo** `Psychometrics_Pupillometry`, file `07_manuscript/chapter2/reports/chapter2_dissertation.qmd` (`fig-scap`); re-sync via `tools/sync_ch3.py` (dissertation files generated, not hand-edited).

**Kable longtables:** R `longtable` tables without `\endhead` repeats (e.g. Appendix B/C kable output) were already single LoT entries; no extra handling.

**Checks (rendered PDF):** No duplicate LoF/LoT numbers. Full lists: see `handoff_lof_lot.txt` in repo root.

**Short titles >15 words (proposals only — not applied)**

| Entry | Proposed `fig-scap` / note |
|---|---|
| Fig. 4.3 | Posterior drift rate and boundary separation by task and effort (M4) |
| Fig. 4.5 | Effects of high versus low physical effort in M4 and robustness variants |
| Fig. 4.6 | Pupil size over the trial by task and physical effort |
| Fig. C.4 | Grip-period pupil size by participant at low and high physical effort |
| Table 3.1 | Demographics and T-MoCA for behavioral and task-evoked pupil samples |
| Table B.4 | Fixed effects for fitted models (missingness in Table B.2) |
| Table C.10 | Physical effort effects across M4 model variants |
| Table C.22 | Exploratory neuropsychological correlations (FDR-adjusted) |

Chapter 2 and Appendix A figure LoF lines unchanged from pre-filter render.

## Task 2 — Table 1.1 (`@tbl-accounts`)

**Files:** `Chapter_1_General_Introduction.qmd`, `filters/table-float.lua`

- Float div: `::: {#tbl-accounts tbl-pos="H" tbl-fontsize="footnotesize" tbl-capskip="0pt" tbl-floatsep="0pt"}` immediately after the §1.3 paragraph that cites it (dash widths `|--------|-------|------------------|------|`).
- Caption text unchanged.
- `tbl-fontsize="footnotesize"` applies `\footnotesize` and 2.5 pt `\tabcolsep` **after** `\caption`. `tbl-capskip` sets local `\captionsetup{skip=...}` before the caption. `tbl-floatsep="0pt"` zeros `\textfloatsep`/`\intextsep`/`\ @fptop` and adds `\enlargethispage{14pt}` for this float only (needed so `[H]` fits below the paragraph on p. 7).
- Body text: **12 pt**; default longtables **`\small`** (~10.95 pt); Table 1.1 body **`\footnotesize`** (~10 pt).

**Layout:** Citing paragraph, closing sentence, caption, and table body all on **printed p. 7**. Chapter 1 ends on p. 7; Chapter 2 begins **p. 8**. LoT lists Table 1.1 on **p. 7** (`handoff_lof_lot.txt` regenerated).

## Task 3 — Wickens (2008) / capacity account

**Source repos (not dissertation chapter qmd):**

- `Psychometrics_Pupillometry` — removed `@wickens2008` from capacity-account cites (2 places); sync → Ch. 3.
- `modeling-pupil-DDM` — removed `@wickens2008` from capacity cites (2 places); sync → Ch. 4.

Wickens remains cited for **multiple resources** in Chapters 1, 2, and 5. Bibliography renders; no orphaned keys.

## Task 4 — Chapter 5 pupil sentence

`Chapter_5_General_Introduction.qmd` §5.2 — single sentence replaced per prompt. PDF shows curly quotes around “different”.

## Task 5 — Chapter 1 age clause

First paragraph: “concurrent demands can disrupt their performance” (no younger-adult comparison).

## Task 6 — Final checks

| Check | Result |
|---|---|
| `??` in rendered text | 0 |
| Duplicate figure/table numbers (LoF/LoT) | 0 |
| Chapter 1 | Printed pp. 1–7 (PDF pp. 21–27); Chapter 2 begins printed p. 8 |
| Table 1.1 | Printed p. 7 (caption + body, below citing paragraph) |

`response_table_comments_1-23.md` updated with Status / Where changed.