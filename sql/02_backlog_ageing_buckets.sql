-- Backlog ageing buckets by team
-- Question: As of 1 January 2027, how old is each team's open backlog?
-- Which teams carry the oldest tickets, not just the most tickets?
--
-- Synthetic sample data only -- no employer or client data.
-- Only open tickets count as backlog: resolved_at IS NULL.
-- Age is measured in whole days from created_at to the as-of date.
-- Buckets: 0-3 days, 4-7 days, 8-14 days, 15+ days.
--
-- Dialect note: this runs as-is in SQLite. In PostgreSQL, replace
--   CAST(julianday('2027-01-01') - julianday(created_at) AS INTEGER)
-- with
--   DATE '2027-01-01' - DATE(created_at)
-- The bucket logic (CASE + SUM) is identical in both.

CREATE TABLE tickets (
    ticket_id   INTEGER PRIMARY KEY,
    team        VARCHAR(50),
    created_at  DATE,
    resolved_at DATE  -- NULL while the ticket is still open
);

INSERT INTO tickets (ticket_id, team, created_at, resolved_at) VALUES
    (1,  'Team Alpha', '2026-12-31', NULL),          -- age 1
    (2,  'Team Alpha', '2026-12-29', NULL),          -- age 3
    (3,  'Team Alpha', '2026-12-27', NULL),          -- age 5
    (4,  'Team Alpha', '2026-12-20', NULL),          -- age 12
    (5,  'Team Alpha', '2026-12-10', NULL),          -- age 22
    (6,  'Team Beta',  '2026-12-30', NULL),          -- age 2
    (7,  'Team Beta',  '2026-12-25', NULL),          -- age 7
    (8,  'Team Beta',  '2026-12-24', NULL),          -- age 8
    (9,  'Team Beta',  '2026-12-15', NULL),          -- age 17
    (10, 'Team Gamma', '2027-01-01', NULL),          -- age 0
    (11, 'Team Gamma', '2026-12-28', NULL),          -- age 4
    (12, 'Team Gamma', '2026-12-18', NULL),          -- age 14
    (13, 'Team Gamma', '2026-12-16', NULL),          -- age 16
    (14, 'Team Alpha', '2026-12-01', '2026-12-20'),  -- closed: excluded
    (15, 'Team Beta',  '2026-11-25', '2026-12-28');  -- closed: excluded

WITH open_backlog AS (
    SELECT
        team,
        CAST(julianday('2027-01-01') - julianday(created_at) AS INTEGER)
            AS age_days
    FROM tickets
    WHERE resolved_at IS NULL
)
SELECT
    team,
    COUNT(*) AS open_tickets,
    SUM(CASE WHEN age_days BETWEEN 0 AND 3  THEN 1 ELSE 0 END) AS days_0_3,
    SUM(CASE WHEN age_days BETWEEN 4 AND 7  THEN 1 ELSE 0 END) AS days_4_7,
    SUM(CASE WHEN age_days BETWEEN 8 AND 14 THEN 1 ELSE 0 END) AS days_8_14,
    SUM(CASE WHEN age_days >= 15            THEN 1 ELSE 0 END) AS days_15_plus,
    MAX(age_days) AS oldest_ticket_days
FROM open_backlog
GROUP BY team
ORDER BY days_15_plus DESC, oldest_ticket_days DESC, team;

-- Expected result on the sample data (as of 2027-01-01):
-- team        open_tickets  days_0_3  days_4_7  days_8_14  days_15_plus  oldest_ticket_days
-- Team Alpha  5             2         1         1          1             22
-- Team Beta   4             1         1         1          1             17
-- Team Gamma  4             1         1         1          1             16
--
-- Why buckets and not just a count or an average: a team can hold a
-- small backlog that is quietly ageing. The 15+ bucket and the oldest
-- ticket surface that risk in a daily MIS review, while the 0-3 bucket
-- shows fresh inflow. An average age would hide both ends.
--
-- Interview talking point: this pairs with SLA % by team
-- (01_sla_percentage_by_team.sql). SLA % measures closed work;
-- ageing buckets measure what is still open. Reporting one without
-- the other lets old tickets disappear from view.
