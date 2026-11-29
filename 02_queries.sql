create database noshowguard;

use noshowguard;

CREATE TABLE clinics (
  clinic_id VARCHAR(5) PRIMARY KEY,
  clinic_name VARCHAR(40) NOT NULL, 
  city VARCHAR(20) NOT NULL,
  tier VARCHAR(10), 
  latitude DECIMAL(8,4), 
  longitude DECIMAL(8,4), 
  temp_c DECIMAL(5,1));

CREATE TABLE appointments (
  appointment_id VARCHAR(8) PRIMARY KEY, 
  patient_id VARCHAR(8) NOT NULL, 
  clinic_id VARCHAR(5) NOT NULL,
  booked_on DATE, appt_date DATE, 
  age INT, gender VARCHAR(1), 
  distance_km DECIMAL(5,1), 
  fee_inr INT,
  booking_channel VARCHAR(10), 
  visit_type VARCHAR(12), 
  reminder_sent VARCHAR(3), 
  prior_no_shows INT,
  status VARCHAR(10), 
  lead_days INT, 
  no_show INT,
  FOREIGN KEY (clinic_id) REFERENCES clinics(clinic_id));

  select count(*) from appointments;

  select count(*) from clinics; 

insert into appointments value ('A0001', 'P509', 'C05', '2025-01-24', '2025-01-25', 60.0, 'F', 18.0, 850, 'Phone', 'Consultation', 'Yes', 1, 'No-Show', 1, 1);
-- MySQL Error (1062): Duplicate entry ‘A0001’ for key ‘appointments.PRIMARY’
 select sum(appointments.no_show) from appointments;

select c.clinic_name, c.city, count(*) as appointments, sum(x.no_show) as no_shows, round(100.0 * sum(x.no_show) / count(*), 1) as no_show_pct
from appointments x
inner join clinics c on x.clinic_id = c.clinic_id 
group by c.clinic_id, c.clinic_name, c.city
order by no_show_pct desc;

select * from appointments;

select 
case 
  WHEN lead_days<=7 then '1-7'
  When lead_days<=14 then '7-14'
  when lead_days <=30 then '8-14' 
  when lead_days>=31 then '15-30' 
  else '31+'
  end as band, count(*) as appoinments, sum(no_show) as no_show,
  ROUND(100.0 * SUM(no_show) / COUNT(*), 1) AS no_show_pct
 from appointments
 group by band
 order by min(lead_days);

WITH monthly AS (
  SELECT
    SUBSTR(appt_date, 1, 7) AS month,
    COUNT(*) AS appointments,
    ROUND(100.0 * SUM(no_show) / COUNT(*), 1) AS no_show_pct
  FROM appointments
  GROUP BY SUBSTR(appt_date, 1, 7)
)
SELECT
  month,
  appointments,
  no_show_pct,
  ROUND(no_show_pct - LAG(no_show_pct) OVER (ORDER BY month), 1) AS change_pp
FROM monthly
ORDER BY month;

WITH clinic_rates AS (
  SELECT
    c.clinic_id,
    c.clinic_name AS clinic,
    c.city,
    100.0 * SUM(a.no_show) / COUNT(*) AS no_show_pct
  FROM clinics c
  INNER JOIN appointments a ON a.clinic_id = c.clinic_id
  GROUP BY c.clinic_id, c.clinic_name, c.city
)

SELECT
  clinic,
  city,
  ROUND(no_show_pct, 1) AS no_show_pct,
  RANK() OVER (PARTITION BY city ORDER BY no_show_pct DESC) AS rank_in_city,
  CASE
    WHEN no_show_pct > (SELECT 100.0 * SUM(no_show) / COUNT(*) FROM appointments) THEN 'above'
    WHEN no_show_pct < (SELECT 100.0 * SUM(no_show) / COUNT(*) FROM appointments) THEN 'below'
    ELSE 'equal'
  END AS vs_overall
FROM clinic_rates
ORDER BY city, rank_in_city;



