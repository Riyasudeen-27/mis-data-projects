# Power BI: SLA % in DAX with DIVIDE and CALCULATE

SLA % answers one question: **of the tickets that closed, how many closed
within the agreed time?** This note builds that measure in Power BI the way I
would build it for a daily MIS dashboard — with the open tickets excluded, so
work still in progress never drags the percentage down.

> All data below is synthetic, created for this example. No employer or
> client data is used.

## Sample data

Table name: `Tickets`

| TicketID | Team  | Status | SLA_Met |
|----------|-------|--------|---------|
| T-001    | Alpha | Closed | TRUE    |
| T-002    | Alpha | Closed | TRUE    |
| T-003    | Alpha | Closed | TRUE    |
| T-004    | Alpha | Closed | TRUE    |
| T-005    | Alpha | Closed | FALSE   |
| T-006    | Beta  | Closed | TRUE    |
| T-007    | Beta  | Closed | TRUE    |
| T-008    | Beta  | Closed | TRUE    |
| T-009    | Beta  | Closed | FALSE   |
| T-010    | Gamma | Closed | TRUE    |
| T-011    | Gamma | Closed | FALSE   |
| T-012    | Gamma | Closed | FALSE   |
| T-013    | Beta  | Open   |         |

`SLA_Met` is a TRUE/FALSE column that is only filled once a ticket closes.
The open ticket (T-013) has no SLA result yet, so it must not enter either
side of the calculation.

## The measures

```dax
Closed Tickets =
CALCULATE (
    COUNTROWS ( Tickets ),
    Tickets[Status] = "Closed"
)
```

```dax
SLA Met Tickets =
CALCULATE (
    COUNTROWS ( Tickets ),
    Tickets[Status] = "Closed",
    Tickets[SLA_Met] = TRUE ()
)
```

```dax
SLA % =
DIVIDE ( [SLA Met Tickets], [Closed Tickets] )
```

Format `SLA %` as a percentage with one decimal place.

## Why it is written this way

- **CALCULATE changes the filter context.** Each measure counts rows only
  after applying its own filters, so the result stays correct whatever the
  report page is showing. Put `Team` on the rows of a matrix and the same
  three measures give each team's SLA % — no extra measures needed.
- **The Status filter is repeated in both measures.** The numerator must be a
  subset of the denominator. If "SLA Met" counted a ticket that "Closed"
  did not, the percentage could pass 100%.
- **DIVIDE instead of `/`.** When a team or a day has no closed tickets yet,
  `DIVIDE` returns blank instead of an error or infinity. A blank on a
  dashboard reads as "no data yet"; an error reads as "broken report".
- **Measures, not calculated columns.** A measure is recalculated for every
  slicer selection (team, month, priority), so one definition serves the
  whole report. A calculated column would freeze the value row by row and
  could not respond to slicers.

## Expected result

| Team    | Closed Tickets | SLA Met Tickets | SLA % |
|---------|---------------:|----------------:|------:|
| Alpha   |              5 |               4 | 80.0% |
| Beta    |              4 |               3 | 75.0% |
| Gamma   |              3 |               1 | 33.3% |
| Overall |             12 |               8 | 66.7% |

The open ticket T-013 appears in none of these numbers. If it were counted
in the denominator, Beta would drop to 60.0% for work that is simply not
finished yet — that is the most common SLA-reporting mistake I see, and the
Status filter in both measures is what prevents it.

## Optional: distance from target

If leadership tracks against a target (90% here, as an example only):

```dax
SLA % vs Target =
[SLA %] - 0.90
```

Format as a percentage. Negative values show how far a team sits below
target, which is easier to act on in a review meeting than the raw SLA %
alone.

## What I would check before publishing

1. Every closed ticket has `SLA_Met` filled — a blank on a closed ticket
   silently counts as "not met".
2. Status values are consistent (`Closed`, not `closed` / `Close` /
   `Resolved`) — clean them in Power Query, not in DAX.
3. The overall SLA % is weighted by ticket volume (8 of 12), never a simple
   average of the team percentages, which would overstate small teams.
