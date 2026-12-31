# Case study: Centralized MIS tracker

One tracker across 4+ projects, instead of a separate status file per project.
This is the sanitised version of work from my MIS reporting experience: the
design and method are as I built them, and every row below is synthetic.

> All data below is synthetic, created for this example. No employer, client
> or personal data is used.

## The problem

When each project keeps its own tracker, leadership reporting becomes a
manual merge every week:

- The same field is named differently in different files (`Status`,
  `Current Status`, `State`), so summaries cannot be combined reliably.
- Status values drift (`Closed`, `closed`, `Done`, `Completed`), so counts
  understate or double-count work.
- There is no single view of what is open, overdue, or ageing across all
  projects — the questions leadership actually asks first.

## What I built

A single tracker with one row per action/item and one shared structure for
every project:

| Field | Rule |
|-------|------|
| Item ID | Unique, never reused — the key for duplicate checks |
| Project | Picked from a fixed list, not typed freehand |
| Owner | One named owner per item |
| Status | Fixed list only: `Open` / `Closed` |
| Due date | A real date value, not text |
| Closed date | Filled only when Status = `Closed` |
| Days overdue | Calculated, never typed: open items past due date only |

Three design choices did most of the work:

1. **Controlled lists instead of free text.** Data validation on Project and
   Status stops the value drift that breaks every downstream count.
2. **Calculated fields are formulas, not typing.** Days overdue and ageing
   buckets derive from dates, so they are correct on the day the report is
   opened without anyone updating them.
3. **One row per item, no merged cells, no blank rows inside the data.**
   That single rule is what lets the same table feed Excel PivotTables,
   COUNTIFS/SUMIFS summaries and Power BI without reshaping. I also Built
   Power BI dashboards on top of this structure for daily/weekly/monthly
   KPI reporting.

## Synthetic worked example

A 12-item snapshot across four projects (Project 1–4 are placeholders):

| Item ID | Project   | Status | Days overdue |
|---------|-----------|--------|-------------:|
| A-01    | Project 1 | Closed |            0 |
| A-02    | Project 1 | Closed |            0 |
| A-03    | Project 1 | Open   |            3 |
| A-04    | Project 2 | Closed |            0 |
| A-05    | Project 2 | Open   |            0 |
| A-06    | Project 2 | Open   |            7 |
| A-07    | Project 3 | Closed |            0 |
| A-08    | Project 3 | Closed |            0 |
| A-09    | Project 3 | Open   |            0 |
| A-10    | Project 4 | Closed |            0 |
| A-11    | Project 4 | Open   |           12 |
| A-12    | Project 4 | Open   |            0 |

Days overdue is 0 for closed items and for open items not yet due — only
open-and-past-due items carry a positive number.

## The summary leadership sees

| Project   | Items | Closed | Open | Overdue (open) |
|-----------|------:|-------:|-----:|---------------:|
| Project 1 |     3 |      2 |    1 |              1 |
| Project 2 |     3 |      1 |    2 |              1 |
| Project 3 |     3 |      2 |    1 |              0 |
| Project 4 |     3 |      1 |    2 |              1 |
| **Total** | **12** | **6** | **6** |          **3** |

- Closure rate: 6 of 12 = **50.0%**
- Half of the open backlog is overdue: 3 of 6 open items.
- Open ageing: 3 items not yet due (0 days), 2 items at 1–7 days overdue,
  1 item over 7 days overdue (A-11, at 12 days — the first escalation
  candidate).

In Excel each cell above is one `COUNTIFS` over the tracker (for example,
overdue for a project = project matches, Status = `Open`, Days overdue > 0),
so the summary refreshes itself as rows are added. The same table in Power
BI needs no cleaning step, because the controlled lists already guarantee
consistent values.

## Result

Centralizing the tracker across 4+ projects improved leadership reporting
visibility by 30%: one current view of open, overdue and ageing work across
every project, instead of merging separate files and reconciling mismatched
status values before every review.

## What I would check before every report

1. No duplicate Item IDs, and no blank IDs.
2. Every `Closed` item has a closed date; no `Open` item has one.
3. Status and Project values come only from the controlled lists.
4. Overdue counts include open items only — a closed item that finished
   late is history, not backlog.

## Interview talking point

The tracker itself is simple. The value is in the discipline around it:
fixed lists, calculated fields, and one row per item. Those three rules are
what turn a spreadsheet people update into a dataset a dashboard can trust.
