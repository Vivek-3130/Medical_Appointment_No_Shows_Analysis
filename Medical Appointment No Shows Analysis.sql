SHOW SCHEMAS;
# Using the desired database
USE medical_appointment_no_shows_analysis;

# Table creation
CREATE TABLE appointments (
    PatientId BIGINT,
    AppointmentID INT,
    Gender VARCHAR(10),
    ScheduledDay VARCHAR(30),
    AppointmentDay VARCHAR(30),
    Age INT,
    Neighbourhood VARCHAR(100),
    Scholarship INT,
    Hipertension INT,
    Diabetes INT,
    Alcoholism INT,
    Handcap INT,
    SMS_received INT,
    `No-show` VARCHAR(10)
);

# Table structure
DESCRIBE appointments;

# For importing the xlsl files
SHOW VARIABLES LIKE 'local_infile';

# Loading the data
LOAD DATA LOCAL INFILE
'C:/Users/admin/Desktop/CodeJam/Data Analytics/MySql/Medical Appointment No Shows Project/KaggleV2-May-2016.csv'
INTO TABLE appointments
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

# Checking the data count
SELECT COUNT(*) FROM appointments;

SELECT * FROM appointments
LIMIT 10;

# Standardising the columns
ALTER TABLE appointments
CHANGE COLUMN Hipertension hypertension INT,
CHANGE COLUMN Handcap disability_count INT,
CHANGE COLUMN `No-show` no_show VARCHAR(4);

ALTER TABLE appointments
CHANGE COLUMN PatientId patientid BIGINT,
CHANGE COLUMN AppointmentID appointmentid INT,
CHANGE COLUMN Gender gender VARCHAR(10),
CHANGE COLUMN ScheduledDay scheduledday VARCHAR(30),
CHANGE COLUMN AppointmentDay appointmentday VARCHAR(30),
CHANGE COLUMN Age age INT,
CHANGE COLUMN Neighbourhood neighbourhood VARCHAR(100),
CHANGE COLUMN Scholarship scholarship INT,
CHANGE COLUMN Diabetes diabetes INT,
CHANGE COLUMN Alcoholism alcoholism INT,
CHANGE COLUMN SMS_received sms_received INT;

# Data Cleaning
-- 1. 
SELECT scheduledday , appointmentday
FROM appointments
LIMIT 10;

ALTER TABLE appointments
ADD COLUMN scheduledday_clean DATETIME,
ADD COLUMN appointmentday_clean DATE;

UPDATE appointments
SET
    scheduledday_clean = STR_TO_DATE(REPLACE(REPLACE(scheduledday, 'T', ''), 'Z', ''),'%Y-%m-%d%H:%i:%s'),
    appointmentday_clean = STR_TO_DATE(REPLACE(REPLACE(appointmentday, 'T', ''), 'Z', ''),'%Y-%m-%d%H:%i:%s')
;

ALTER TABLE appointments
DROP COLUMN appointmentday,
DROP COLUMN scheduledday;

ALTER TABLE appointments
CHANGE COLUMN scheduledday_clean scheduledday DATETIME,
CHANGE COLUMN appointmentday_clean appointmentday DATE;


UPDATE appointments
SET no_show = TRIM(no_show); -- Removing the unnecessary space

-- 2.
SELECT MIN(age),MAX(age) 
FROM appointments;

DELETE FROM appointments
WHERE age = -1;

-- 3.
ALTER TABLE appointments
ADD COLUMN lead_time_days INT;

UPDATE appointments
SET lead_time_days = DATEDIFF(appointmentday,DATE(scheduledday));

SELECT MIN(lead_time_days),MAX(lead_time_days)
FROM appointments;

SELECT *
FROM appointments
WHERE lead_time_days < 0;

DELETE FROM appointments 
WHERE lead_time_days < 0;

-- Data Exploration
-- 1. What's our overall no-show rate?
SELECT no_show, 
COUNT(*) AS total_appointments,
ROUND(COUNT(no_show)*100/(SELECT COUNT(*) FROM appointments),2) AS no_show_pct
FROM appointments
GROUP BY no_show
ORDER BY no_show_pct ASC;

-- 2. Does the day of the week matter?
SELECT 
    DAYNAME(appointmentday) AS appointment_day,
    COUNT(*) AS total_appointments,
    SUM(CASE WHEN no_show LIKE '%Yes%' THEN 1 ELSE 0 END) AS no_shows,
    ROUND(SUM(CASE WHEN no_show LIKE '%Yes%' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS no_show_pct
FROM appointments
GROUP BY DAYNAME(appointmentday)
ORDER BY no_show_pct DESC;

-- 3. Does lead time matter?(difference in the scheduled day and the main appointment day)
SELECT 
CASE
    WHEN lead_time_days = 0 THEN "Same Day"
    WHEN lead_time_days BETWEEN 1 AND 3 THEN "Short (1-3 Days)"
    WHEN lead_time_days BETWEEN 3 AND 7 THEN "Within a week"
    ELSE "Long Lead 8+ Days"
END AS lead_time_bucket,
COUNT(*) AS total_appointments, -- This tells the total appointments scheduled on that day
SUM(CASE WHEN no_show LIKE '%Yes%' THEN 1 ELSE 0 END) AS no_shows, -- This shows the successful completion of the appointments
ROUND(SUM(CASE WHEN no_show LIKE '%Yes%' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS no_show_pct
FROM appointments
GROUP BY lead_time_bucket
ORDER BY no_show_pct DESC;

-- 4. Do age groups affect no-show rates?
SELECT
	CASE
		WHEN Age BETWEEN 0 AND 12 THEN 'Child'
		WHEN Age BETWEEN 13 AND 19 THEN 'Teen'
        WHEN Age BETWEEN 20 AND 39 THEN 'Young Adult'
        WHEN Age BETWEEN 40 AND 59 THEN 'Adult'
		ELSE 'Senior'
	END AS age_group,
COUNT(*) AS total_appointments, -- This tells the total appointments scheduled on that day
SUM(CASE WHEN no_show LIKE '%Yes%' THEN 1 ELSE 0 END) AS no_shows, -- This shows the successful completion of the appointments
ROUND(SUM(CASE WHEN no_show LIKE '%Yes%' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS no_show_pct
FROM appointments
GROUP BY age_group
ORDER BY no_show_pct DESC;

-- 5. Do SMS reminders help?
SELECT 
CASE
 WHEN sms_received = 1 THEN "SMS Recevied" ELSE "No SMS Recevied" END AS sms_status,
COUNT(*) AS total_appointments, -- This tells the total appointments scheduled on that day
SUM(CASE WHEN no_show LIKE '%Yes%' THEN 1 ELSE 0 END) AS no_shows, -- This shows the successful completion of the appointments
ROUND(SUM(CASE WHEN no_show LIKE '%Yes%' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS no_show_pct
FROM appointments
GROUP BY sms_status
ORDER BY no_show_pct DESC;

-- 6. Which neighbourhoods have the highest risk?
SELECT
    neighbourhood,
    COUNT(*) AS total_appointments,
    SUM(CASE WHEN no_show LIKE '%Yes%' THEN 1 ELSE 0 END) AS no_shows,
    ROUND(
        SUM(CASE WHEN no_show LIKE '%Yes%' THEN 1 ELSE 0 END)
        * 100.0 / COUNT(*), 2
    ) AS no_show_rate,
    RANK() OVER (
        ORDER BY
        SUM(CASE WHEN no_show LIKE '%Yes%' THEN 1 ELSE 0 END)
        * 100.0 / COUNT(*) DESC
    ) AS risk_rank
FROM appointments
GROUP BY neighbourhood
HAVING COUNT(*) >= 100
ORDER BY no_show_rate DESC
LIMIT 15;

-- Patient-level risk scoring :- Predicting the no show in the next appointment that's why consider data of current row - 1
SELECT 
patientid, 
appointmentid,
appointmentday, 
no_show,

COUNT(*) 
OVER(PARTITION BY patientid ORDER BY appointmentday
ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING ) AS prior_appointments,

SUM(CASE WHEN no_show LIKE "%Yes%" THEN 1 ELSE 0 END)
OVER(PARTITION BY patientid ORDER BY appointmentday
ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING ) AS prior_no_shows

FROM appointments
ORDER BY patientid, appointmentday;


-- View creation for patient_history
DROP VIEW appointment_risk1;

CREATE VIEW appointment_risk AS
WITH patient_history AS (
    SELECT
        patientId,
        appointmentID,
        appointmentDay,
        neighbourhood,
        lead_time_days,
        sms_received,
        scholarship,
        no_show,
        COUNT(*) OVER (
            PARTITION BY PatientId 
            ORDER BY AppointmentDay 
            ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
        ) AS prior_appointments,
        
        SUM(CASE WHEN no_show LIKE '%Yes%' THEN 1 ELSE 0 END) OVER (
            PARTITION BY PatientId 
            ORDER BY AppointmentDay 
            ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
        ) AS prior_no_shows
    FROM appointments
)
SELECT
    patientId,
    appointmentID,
    appointmentDay,
    neighbourhood,
    lead_time_days,
    prior_appointments,
    prior_no_shows,
    ROUND(prior_no_shows / NULLIF(prior_appointments, 0), 2) AS prior_no_show_rate,
    CASE
        WHEN prior_appointments = 0 THEN 'New Patient - Monitor'
        WHEN (prior_no_shows / NULLIF(prior_appointments, 0)) >= 0.5 OR lead_time_days >= 8 THEN 'High Risk'
        WHEN (prior_no_shows / NULLIF(prior_appointments, 0)) >= 0.2 OR lead_time_days BETWEEN 4 AND 7 THEN 'Medium Risk'
        ELSE 'Low Risk'
    END AS risk_tier
FROM patient_history;

-- Running the View
SELECT
* 
FROM appointment_risk
WHERE risk_tier = 'High Risk' && prior_no_show_rate = 1
ORDER BY AppointmentDay
LIMIT 50;


-- Automating the neighbourhood selection :-analyse appointments for a particular neighbourhood.
DROP PROCEDURE IF EXISTS neighbourhood_analysis;

DELIMITER //
CREATE PROCEDURE neighbourhood_analysis(
    IN neighbourhood_name VARCHAR(100)
)
BEGIN
    SELECT
        neighbourhood,
        COUNT(*) AS total_appointments,

        SUM(CASE WHEN no_show LIKE '%Yes%' THEN 1 ELSE 0 END) AS no_shows,
        ROUND(SUM(CASE WHEN no_show LIKE '%Yes%' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS no_show_rate
    FROM appointments
    WHERE neighbourhood = neighbourhood_name
    GROUP BY neighbourhood;
END //
DELIMITER ;


-- For exporting as CSV

SELECT * FROM appointments;

SELECT * FROM appointment_risk;

















