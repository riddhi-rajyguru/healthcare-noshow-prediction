-- =====================================================
-- Create clean view: clean_appointments
-- Purpose: Apply all cleaning rules in one place.
--          The raw table `appointments` is never modified.
-- =====================================================

CREATE VIEW clean_appointments AS
SELECT
    *,
    (handicap > 0)::int                           AS has_handicap,
    (appointment_day::date - scheduled_day::date) AS waiting_days
FROM appointments
WHERE age BETWEEN 0 AND 110
  AND appointment_day::date >= scheduled_day::date;

-- Check the row count
SELECT COUNT(*) AS clean_rows FROM clean_appointments;

-- Output: clean_rows = 110516

-- Result: 110,527 raw rows -> 110,516 clean rows (11 excluded, about 0.01%).
-- Exclusions: 6 rows by age rule (1 negative, 5 at age 115)
--             5 rows by date rule (appointment before booking)
-- New columns: has_handicap (1 if handicap > 0)
--              waiting_days (appointment date - booking date)