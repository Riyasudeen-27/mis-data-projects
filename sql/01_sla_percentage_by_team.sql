-- SLA % by team
-- Question: For tickets closed in December 2026, what percentage of each
-- team's tickets were resolved on or before their SLA due time?
--
-- Synthetic sample data only -- no employer or client data.
-- Denominator = tickets closed in the period. Tickets still open are
-- excluded, so an open ticket is not counted as either met or breached.

CREATE TABLE tickets (
    ticket_id   INTEGER PRIMARY KEY,
    team        VARCHAR(50),
    created_at  TIMESTAMP,
    sla_due_at  TIMESTAMP,
    resolved_at TIMESTAMP  -- NULL while the ticket is still open
);

INSERT INTO tickets (ticket_id, team, created_at, sla_due_at, resolved_at) VALUES
    (1,  'Team Alpha', '2026-12-01 09:00', '2026-12-02 09:00', '2026-12-01 15:00'),
    (2,  'Team Alpha', '2026-12-02 10:00', '2026-12-03 10:00', '2026-12-03 09:30'),
    (3,  'Team Alpha', '2026-12-03 11:00', '2026-12-04 11:00', '2026-12-05 12:00'),
    (4,  'Team Alpha', '2026-12-04 09:00', '2026-12-05 09:00', '2026-12-04 16:00'),
    (5,  'Team Alpha', '2026-12-05 14:00', '2026-12-06 14:00', '2026-12-06 10:00'),
    (6,  'Team Beta',  '2026-12-01 08:30', '2026-12-02 08:30', '2026-12-02 08:00'),
    (7,  'Team Beta',  '2026-12-02 13:00', '2026-12-03 13:00', '2026-12-04 09:00'),
    (8,  'Team Beta',  '2026-12-03 09:15', '2026-12-04 09:15', '2026-12-03 17:00'),
    (9,  'Team Beta',  '2026-12-04 15:00', '2026-12-05 15:00', '2026-12-05 11:00'),
    (10, 'Team Gamma', '2026-12-01 10:00', '2026-12-02 10:00', '2026-12-03 10:00'),
    (11, 'Team Gamma', '2026-12-02 09:00', '2026-12-03 09:00', '2026-12-04 09:00'),
    (12, 'Team Gamma', '2026-12-05 09:00', '2026-12-06 09:00', '2026-12-05 18:00'),
    (13, 'Team Gamma', '2026-12-06 09:00', '2026-12-07 09:00', NULL);

SELECT
    team,
    COUNT(*) AS tickets_closed,
    SUM(CASE WHEN resolved_at <= sla_due_at THEN 1 ELSE 0 END) AS met_sla,
    SUM(CASE WHEN resolved_at >  sla_due_at THEN 1 ELSE 0 END) AS breached_sla,
    ROUND(
        100.0 * SUM(CASE WHEN resolved_at <= sla_due_at THEN 1 ELSE 0 END)
        / COUNT(*),
        1
    ) AS sla_percentage
FROM tickets
WHERE resolved_at IS NOT NULL
  AND resolved_at >= '2026-12-01'
  AND resolved_at <  '2027-01-01'
GROUP BY team
ORDER BY sla_percentage DESC, team;

-- Expected result on the sample data:
-- team        tickets_closed  met_sla  breached_sla  sla_percentage
-- Team Alpha  5               4        1             80.0
-- Team Beta   4               3        1             75.0
-- Team Gamma  3               1        2             33.3
--
-- Why 100.0 and not 100: in several SQL dialects, integer / integer
-- truncates (4 / 5 = 0). Multiplying by 100.0 first forces decimal
-- division, so the percentage is correct.
--
-- Interview talking point: the same logic drives an SLA % KPI card in
-- Power BI -- met / closed -- with open tickets shown separately as
-- backlog, never mixed into the SLA denominator.
