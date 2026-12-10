# 🏥Medical Appointment No-Show Analysis

</p>

## 📝Business Problem

Missed medical appointments create scheduling inefficiencies, waste clinical capacity, and can delay patient care. This project analyses appointment records to understand which factors are associated with patients not attending their scheduled appointments.

The goal is to identify patterns in no-shows, highlight neighbourhoods and appointment characteristics with higher no-show rates, and create a practical patient-level risk tier that can help clinics prioritize reminders and follow-up.

## Data & Tools

- **Dataset:** Medical Appointment No Shows — `KaggleV2-May-2016.csv`
- **Original data:** 110,527 appointment records and 14 columns
- **Final cleaned data:** 110,521 appointment records
- **Database:** MySQL Workbench
- **Visualization:** Tableau Desktop Public Edition
- **Techniques:** Data cleaning, date conversion, aggregations, conditional logic, CTEs, window functions, views, stored procedures, calculated fields, filters, and dashboard design

The dataset contains appointment and patient attributes such as age, gender, neighbourhood, scholarship status, hypertension, diabetes, alcoholism, disability count, SMS receipt, scheduled date, appointment date, and no-show status.

## Approach / Methodology

### 1. Data preparation and cleaning

- Created the `appointments` table and imported the CSV data into MySQL.
- Standardized column names, including `hypertension`, `disability_count`, and `no_show`.
- Converted the scheduled timestamp and appointment date fields into usable date/time types.
- Removed leading/trailing whitespace from the `no_show` field.
- Removed records with an invalid age value of `-1`.
- Calculated `lead_time_days` as the number of calendar days between scheduling and the appointment.
- Removed records with a negative lead time.
- The cleaned appointment table contains **110,521 records**, compared with 110,527 in the original dataset.

### 2. Exploratory analysis

Used SQL aggregations and conditional calculations to investigate:

- Overall no-show rate.
- No-show rates by day of the week.
- No-show rates by lead-time bucket.
- No-show rates across age groups.
- No-show rates for appointments with and without an SMS reminder.
- Neighbourhood-level no-show rates, ranking neighbourhoods with at least 100 appointments.

### 3. Patient-level risk analysis

Created a patient history calculation using window functions. For each appointment, the calculation counts the patient's previous appointments and previous no-shows, excluding the current appointment from the historical totals.

A reusable SQL view named `appointment_risk` calculates:

- `prior_appointments`
- `prior_no_shows`
- `prior_no_show_rate`
- `risk_tier`

The risk tiers are assigned using rule-based conditions:

| Risk tier | Rule |
|---|---|
| **New Patient - Monitor** | No previous appointments are available |
| **High Risk** | Previous no-show rate is at least 50%, or lead time is 8 days or more |
| **Medium Risk** | Previous no-show rate is at least 20%, or lead time is 4–7 days |
| **Low Risk** | Does not meet the conditions above |

These tiers are a transparent prioritization rule based on appointment history and lead time. They are not machine-learning predictions or calibrated probabilities.

### 4. Neighbourhood analysis automation

Created a stored procedure named `neighbourhood_analysis` that accepts a neighbourhood name and returns its appointment count, no-show count, and no-show rate. This makes it possible to reuse the same analysis for different neighbourhoods without rewriting the query.

### 5. Tableau dashboard

Connected Tableau to the cleaned appointment data and the exported patient risk-tier data. The dashboard brings the main KPIs and analysis together in one view.

Dashboard components:

- **KPI cards:** Total appointments, no-show rate, and average lead time.
- **No-show rate by day of week:** Compares attendance patterns across weekdays.
- **No-show rate by lead time:** Compares same-day, short, weekly, and long-lead appointments.
- **Top 15 highest-rate neighbourhoods:** Ranks neighbourhoods with at least 100 appointments.
- **Risk tier breakdown:** Shows the proportion of appointments in each risk category.
- **High-risk patient table:** Displays appointment ID, neighbourhood, prior no-show rate, and risk tier.
- **Risk Tier filter:** Allows the dashboard to be filtered by High Risk, Medium Risk, Low Risk, and New Patient - Monitor.

###  Tableau Dashboard

![Medical Appointment No-Show Dashboard](https://github.com/Vivek-3130/Medical_Appointment_No_Shows_Analysis/blob/main/No%20Show%20Appointment%20Dashboard.jpg)

*Interactive Tableau dashboard showing appointment KPIs, no-show patterns, neighbourhood rankings, and patient risk tiers.*

## Key SQL Techniques Used

- **Conditional aggregation:** `SUM(CASE WHEN ... THEN 1 ELSE 0 END)` to count no-shows and calculate rates.
- **Date functions:** `STR_TO_DATE()`, `REPLACE()`, `DATE()`, `DATEDIFF()`, and `DAYNAME()` for date preparation and time-based analysis.
- **CTEs:** Used a `patient_history` CTE to make patient-level history calculations reusable and readable.
- **Window functions:** `COUNT() OVER()` and `SUM() OVER()` with `PARTITION BY` and an ordered window frame to calculate prior appointment history while excluding the current appointment.
- **Ranking:** `RANK() OVER()` to rank neighbourhoods by no-show rate.
- **CASE statements:** Used to create age groups, lead-time categories, and patient risk tiers.
- **Views:** Created `appointment_risk` to expose the patient-level risk analysis as a reusable dataset.
- **Stored procedures:** Created `neighbourhood_analysis` to run neighbourhood-specific analysis using an input parameter.
- **NULL handling:** Used `NULLIF()` to avoid division by zero when calculating prior no-show rates.

## Results & Key Findings

### Overall performance

| Metric | Result |
|---|---:|
| Total appointments after cleaning | **110,521** |
| No-show appointments | **22,314** |
| Overall no-show rate | **20.19%** |
| Average lead time | **10.18 days** |

### 1. Longer lead times are associated with higher no-show rates

| Lead-time bucket | No-show rate |
|---|---:|
| Same Day | **4.65%** |
| Short (1–3 Days) | **22.89%** |
| Within a Week (4–7 Days) | **25.20%** |
| Long Lead (8+ Days) | **32.06%** |

Appointments scheduled 8 or more days in advance had the highest no-show rate. Same-day appointments had the lowest rate. This suggests that appointments booked further in advance may benefit from additional reminders or confirmation steps.

### 2. No-show rates vary by day of the week

| Day | No-show rate |
|---|---:|
| Saturday | **23.08%** |
| Friday | **21.23%** |
| Monday | **20.64%** |
| Tuesday | **20.09%** |
| Wednesday | **19.69%** |
| Thursday | **19.35%** |

Saturday had the highest no-show rate, while Thursday had the lowest among the listed appointment days.

### 3. No-show rates differ across age groups

| Age group | No-show rate |
|---|---:|
| Teen (13–19) | **25.95%** |
| Young Adult (20–39) | **23.13%** |
| Child (0–12) | **20.47%** |
| Adult (40–59) | **18.81%** |
| Senior (60+) | **15.31%** |

Teenagers had the highest no-show rate among the age groups, while seniors had the lowest.

### 4. SMS receipt is associated with a higher observed no-show rate in this dataset

| SMS status | Appointments | No-show rate |
|---|---:|---:|
| No SMS received | 75,039 | **16.70%** |
| SMS received | 35,482 | **27.57%** |

The observed no-show rate is higher among appointments marked as having received an SMS. This is an association, not evidence that SMS reminders increase no-shows. The data does not establish why reminders were sent to particular appointments, so this result should be investigated before changing reminder policy.

### 5. Neighbourhoods show meaningful variation

Among neighbourhoods with at least 100 appointments, the highest no-show rates included:

| Neighbourhood | No-show rate |
|---|---:|
| Santos Dumont | **28.92%** |
| Santa Cecília | **27.46%** |
| Santa Clara | **26.48%** |
| Itararé | **26.27%** |
| Jesus de Nazareth | **24.40%** |

Santos Dumont had the highest no-show rate among the neighbourhoods meeting the minimum appointment-volume threshold.

### 6. Patient risk-tier distribution

| Risk tier | Appointments | Share |
|---|---:|---:|
| New Patient - Monitor | 61,743 | **55.87%** |
| High Risk | 22,518 | **20.37%** |
| Low Risk | 17,296 | **15.65%** |
| Medium Risk | 8,964 | **8.11%** |

Around one in five appointments falls into the High Risk tier under the project's rule-based classification. More than half are first appointments with no previous appointment history, so they are kept in a separate monitoring category.

## Recommendations

- **Prioritize long-lead appointments:** Use confirmation messages or follow-up closer to the appointment date for appointments booked 8 or more days in advance.
- **Review high-risk patients:** Use the risk-tier view to help staff identify patients with repeated prior no-shows or long lead times and prioritize appropriate follow-up.
- **Investigate neighbourhood-level differences:** Work with local clinic teams to understand barriers affecting neighbourhoods with higher no-show rates.
- **Review appointment-day patterns:** Examine staffing, clinic schedules, and appointment availability on days with higher no-show rates.
- **Evaluate SMS targeting:** Investigate how SMS reminders are assigned and compare similar patient groups before drawing conclusions about reminder effectiveness.
- **Monitor new patients:** Since no prior attendance history exists for first-time patients, use standard confirmation and reminder processes while building an attendance history.

## Project Files

- `Medical Appointment No Shows Analysis.sql` — database creation, import, cleaning, exploratory queries, risk view, and stored procedure.
- `Neighbourhood_Testing.sql` — sample neighbourhood lookup and stored procedure test.
- `Medical Appointments.csv` — cleaned appointment-level dataset exported for Tableau.
- `Medical Appointments Risk Tier.csv` — patient-level risk-tier dataset exported from the SQL view.
- `Medical Appointment No-Show Analysis.twb` — Tableau workbook containing the dashboard.

## Notes & Limitations

- The risk tiers are rule-based and have not been validated as a predictive model. They should support investigation and prioritization, not be treated as a clinical decision tool.
- The SMS comparison is observational. It should not be interpreted as a causal estimate of reminder effectiveness.
- Neighbourhood rankings use a minimum threshold of 100 appointments to reduce the influence of very small appointment counts.
- The dashboard's lead-time buckets are Same Day (0), Short (1–3), Within a Week (4–7), and Long Lead (8+). Keep the SQL exploratory CASE expression aligned with these boundaries when rerunning the lead-time analysis.
- The project uses historical appointment data from 2016; results may not represent current appointment patterns.

---

<p align="center">

**Medical Appointment No-Show Analysis | SQL + Tableau**

</p>
'''
