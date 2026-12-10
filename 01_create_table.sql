-- =====================================================
-- Step 1: Create table
-- Database: Healthcare_project
-- Source: Kaggle "Medical Appointment No Shows" (110,527 rows)
-- =====================================================

CREATE TABLE appointments (
    patient_id      NUMERIC,
    appointment_id  BIGINT PRIMARY KEY,
    gender          VARCHAR(10),
    scheduled_day   TIMESTAMP,
    appointment_day TIMESTAMP,
    age             INT,
    neighbourhood   VARCHAR(100),
    scholarship     INT,
    hypertension    INT,
    diabetes        INT,
    alcoholism      INT,
    handicap        INT,
    sms_received    INT,
    no_show         VARCHAR(5)
);

-- Note: the data was imported from the Kaggle CSV file into this table.