-- =====================================================
-- Data Quality Checks on raw table: appointments
-- Raw table is never modified. All cleaning rules are
-- applied later in the view clean_appointments.
-- =====================================================


-- Step 1: Age check
SELECT
    COUNT(*)                          AS total_rows,
    MIN(age)                          AS min_age,
    MAX(age)                          AS max_age,
    COUNT(*) FILTER (WHERE age < 0)   AS negative_age,
    COUNT(*) FILTER (WHERE age = 0)   AS age_zero,
    COUNT(*) FILTER (WHERE age > 100) AS age_over_100
FROM appointments;

-- Output: total_rows = 110527 | min_age = -1 | max_age = 115
--         negative_age = 1 | age_zero = 3539 | age_over_100 = 7

-- Finding 1: 1 row has age = -1 (impossible value). Decision: exclude.
-- Finding 2: 3,539 rows have age = 0 (infants under 1 year). Decision: keep.
-- Finding 3: 7 rows have age > 100 (2 rows at 102, 5 rows at 115).
--            102 is possible, 115 is impossible. Decision: keep 102, exclude 115.
-- Final rule: age BETWEEN 0 AND 110 (6 rows excluded)

SELECT age, COUNT(*) AS rows_count
FROM appointments
WHERE age > 100
GROUP BY age
ORDER BY age;

-- Output: 102 = 2 rows | 115 = 5 rows


-- Step 2: Duplicates and missing values
SELECT
    COUNT(*)                                        AS total_rows,
    COUNT(DISTINCT appointment_id)                  AS unique_appointments,
    COUNT(*) FILTER (WHERE patient_id IS NULL)      AS null_patient_id,
    COUNT(*) FILTER (WHERE scheduled_day IS NULL)   AS null_scheduled_day,
    COUNT(*) FILTER (WHERE appointment_day IS NULL) AS null_appointment_day,
    COUNT(*) FILTER (WHERE gender IS NULL)          AS null_gender,
    COUNT(*) FILTER (WHERE no_show IS NULL)         AS null_no_show
FROM appointments;

-- Output: total_rows = 110527 | unique_appointments = 110527 | all NULL counts = 0
-- Finding: no duplicate appointment IDs and no NULLs in the key columns.
--          (appointment_id is the primary key, so duplicates are blocked at load time.)
-- Decision: no rule needed.


-- Step 3: Date check and waiting days
SELECT
    MIN(scheduled_day)::date                       AS earliest_scheduled,
    MAX(scheduled_day)::date                       AS latest_scheduled,
    MIN(appointment_day)::date                     AS earliest_appointment,
    MAX(appointment_day)::date                     AS latest_appointment,
    COUNT(*) FILTER (WHERE appointment_day::date < scheduled_day::date) AS appt_before_booking,
    COUNT(*) FILTER (WHERE appointment_day::date = scheduled_day::date) AS same_day_appts,
    MAX(appointment_day::date - scheduled_day::date)                    AS max_waiting_days
FROM appointments;

-- Output: earliest_scheduled = 2015-11-10 | latest_scheduled = 2016-06-08
--         earliest_appointment = 2016-04-29 | latest_appointment = 2016-06-08
--         appt_before_booking = 5 | same_day_appts = 38563 | max_waiting_days = 179

-- Finding 1: 5 rows have an appointment date before the booking date (impossible).
--            Decision: exclude (rule: appointment_day::date >= scheduled_day::date).
-- Finding 2: 38,563 appointments (about 34.9%) were booked and held on the same day.
--            Decision: keep.
-- Finding 3: Maximum waiting time is 179 days. Decision: keep.


-- Step 4: Flag columns and categories
SELECT
    COUNT(*) FILTER (WHERE scholarship  NOT IN (0,1)) AS bad_scholarship,
    COUNT(*) FILTER (WHERE hypertension NOT IN (0,1)) AS bad_hypertension,
    COUNT(*) FILTER (WHERE diabetes     NOT IN (0,1)) AS bad_diabetes,
    COUNT(*) FILTER (WHERE alcoholism   NOT IN (0,1)) AS bad_alcoholism,
    COUNT(*) FILTER (WHERE sms_received NOT IN (0,1)) AS bad_sms_received,
    COUNT(*) FILTER (WHERE handicap     NOT IN (0,1)) AS handicap_not_0_1,
    COUNT(*) FILTER (WHERE gender   NOT IN ('M','F')) AS bad_gender,
    COUNT(*) FILTER (WHERE no_show NOT IN ('Yes','No')) AS bad_no_show
FROM appointments;

-- Output: all counts = 0 except handicap_not_0_1 = 199

SELECT handicap, COUNT(*) AS rows_count
FROM appointments
GROUP BY handicap
ORDER BY handicap;

-- Output: 0 = 108286 | 1 = 2042 | 2 = 183 | 3 = 13 | 4 = 3
-- Finding: 199 rows (about 0.18%) have handicap = 2, 3 or 4, which the dataset does not document.
-- Decision: keep all rows. Add has_handicap = 1 if handicap > 0 in the view.
-- Assumption: values above 1 are treated as "has a disability".


-- Step 5: Neighbourhood check
SELECT
    COUNT(DISTINCT neighbourhood) AS unique_neighbourhoods,
    COUNT(*) FILTER (WHERE neighbourhood <> TRIM(neighbourhood)) AS extra_spaces
FROM appointments;

-- Output: unique_neighbourhoods = 81 | extra_spaces = 0

SELECT neighbourhood, COUNT(*) AS appointment_count
FROM appointments
GROUP BY neighbourhood
ORDER BY appointment_count
LIMIT 10;

-- Output (smallest): PARQUE INDUSTRIAL = 1 | ILHAS OCEÂNICAS DE TRINDADE = 2
--                    AEROPORTO = 8 | ILHA DO FRADE = 10 | ILHA DO BOI = 35 ...
-- Finding: no spelling or spacing problems, but some areas have very few appointments.
-- Decision: keep all rows. Group rare areas into "OTHER" later during modelling.