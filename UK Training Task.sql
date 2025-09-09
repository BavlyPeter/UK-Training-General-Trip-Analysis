--- Bavly Peter Barsoum

create database UK_Training
use UK_Training

------------------------
select * from railway 
------------------------

---------------------------------------------------------------
-------------------- General Trip Analysis --------------------
---------------------------------------------------------------

-- Total Transactions
select count(*) as total_transactions 
from railway

-- Total Revenue
select SUM(Price) as total_revenue 
from railway

-- Top Departure Stations
select "Departure_Station", COUNT(*) as trips 
from railway
group by "Departure_Station"
order by trips desc

-- Top Arrival Destinations
select "Arrival_Destination", COUNT(*) as trips 
from railway
group by "Arrival_Destination"
order by trips desc


-----------------------------------------------------------------
-------------------- Timing & Delay Analysis --------------------
-----------------------------------------------------------------

-- Delayed Trips Count

SELECT count(Journey_Status) AS delayed_trips 
FROM railway
where Journey_Status = 'Delayed'

-- Average Delay (All Trips)
alter table railway
add delayinmin int

update railway
set delayinmin=DATEDIFF(MINUTE, Arrival_Time, Actual_Arrival_Time)

SELECT ROUND(AVG(delayinmin), 2) AS avg_delay_minutes
FROM railway

-- Average Delay (Delayed Trips Only)

SELECT ROUND(AVG(delayinmin), 2) AS avg_delay_minutes_delayed_only
FROM railway
where Journey_Status = 'Delayed'

-- Top 5 Delaying Departure Stations
SELECT "Departure_Station",
       ROUND(AVG(delayinmin), 2) AS avg_delay_minutes,
       COUNT(*) AS trips
FROM railway
GROUP BY "Departure_Station"
HAVING COUNT(*) >= 50 -- avoid tiny-sample bias
ORDER BY avg_delay_minutes DESC LIMIT 5



-- Delay Rate (%)

select Arrival_Destination,[Total_Trips],total_delay ,cast(round(cast (total_delay as float)/ cast( [Total_Trips]as float),2)*100 as varchar(max)) + '%' as [delay_rate]
from 
(
select Arrival_Destination,count(Transaction_ID)as [Total_Trips],
sum(case when Journey_Status = 'Delayed' then 1 else 0 end) as total_delay
from railway
group by Arrival_Destination
) as delay_table



-- Most Delayed Routes
alter table railway
add rout varchar(max)

update railway
set rout= Departure_Station+' -> '+Arrival_Destination


SELECT rout,
       ROUND(AVG(delayinmin), 2) AS avg_delay_minutes,
       COUNT(*) AS trips
FROM railway
GROUP BY rout
HAVING COUNT(*) >= 30
ORDER BY avg_delay_minutes DESC





-------------------------------------------------------------------
-------------------- Payment & Refund Analysis --------------------
-------------------------------------------------------------------

-- Payment Method Analysis
SELECT "Payment_Method",
       COUNT(*) AS transactions,
       ROUND(AVG(Price), 2) AS avg_price,
       SUM(Price) AS revenue
FROM railway
GROUP BY "Payment_Method"
ORDER BY transactions DESC

-- Refund Request Count
SELECT SUM(cast(Refund_Request as int)) AS refund_requests
FROM railway

-- Refund Rate (%)

select Arrival_Destination,[Total_Trips],total_refund ,cast(round(cast (total_refund as float)/ cast( [Total_Trips]as float),2)*100 as varchar(max)) + '%' as [refund_rate]
from 
(
select Arrival_Destination,count(Transaction_ID)as [Total_Trips],
sum(case when Refund_Request = '1' then 1 else 0 end) as total_refund
from railway
group by Arrival_Destination
) as refund_table



--------------------------------------------------------------------
-------------------- Ticket & Railcard Analysis --------------------
--------------------------------------------------------------------

-- Railcard Usage
SELECT COALESCE(Railcard, '(None)') AS railcard,
       COUNT(*) AS trips,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM railway), 2) AS pct_of_trips
FROM railway
GROUP BY railcard
ORDER BY trips DESC

-- Railcard Delay Analysis

SELECT COALESCE(Railcard, '(None)') AS railcard,
       COUNT(*) AS trips,
       ROUND(AVG(delayinmin), 2) AS avg_delay_minutes
FROM railway
GROUP BY railcard
ORDER BY avg_delay_minutes DESC

-- Revenue by Ticket Class
SELECT "Ticket_Class",
       SUM(Price) AS revenue,
       COUNT(*) AS trips,
       ROUND(AVG(Price), 2) AS avg_ticket_price
FROM railway
GROUP BY "Ticket_Class"
ORDER BY revenue DESC

-- Trips by Ticket Type
SELECT "Ticket_Type", COUNT(*) AS trips
FROM railway
GROUP BY "Ticket_Type"
ORDER BY trips DESC

-- Delay by Ticket Type
SELECT "Ticket_Type",
       ROUND(sum(delayinmin), 2) AS delay_minutes
FROM railway
GROUP BY "Ticket_Type"
ORDER BY avg_delay_minutes DESC



---------------------------------------------------------------------
-------------------- Advanced Date/Time Analysis --------------------
---------------------------------------------------------------------

-- Trips by Day of Week

alter table railway
add journey_dow varchar(max)

update railway
set journey_dow= DATENAME(WEEKDAY, [Date_of_Journey])


SELECT journey_dow, COUNT(*) AS trips
FROM railway
GROUP BY journey_dow
ORDER BY
  CASE journey_dow
    WHEN 'Sunday' THEN 1
    WHEN 'Monday' THEN 2
    WHEN 'Tuesday' THEN 3
    WHEN 'Wednesday' THEN 4
    WHEN 'Thursday' THEN 5
    WHEN 'Friday' THEN 6
    WHEN 'Saturday' THEN 7
  END;

-- Peak Purchase Hours (Top 5)
SELECT left(Time_of_Purchase,2) as Peak_Purchase_Hours , COUNT(*) AS purchases
FROM railway
GROUP BY left(Time_of_Purchase,2)
ORDER BY purchases DESC


-- Monthly Seasonality
SELECT month (Date_of_Journey) as month_of_journey , COUNT(*) AS trips
FROM railway
GROUP BY Date_of_Journey
ORDER BY Date_of_Journey

-- Yearly Analysis
SELECT year (Date_of_Journey) as year_of_journey , COUNT(*) AS trips, SUM(Price) AS revenue
FROM railway
GROUP BY Date_of_Journey
ORDER BY Date_of_Journey

-- Monthly Trip Trend
SELECT month (Date_of_Journey) as month_of_journey , COUNT(*) AS trips
FROM railway
GROUP BY Date_of_Journey
ORDER BY Date_of_Journey

-- Busiest Travel Days (Top 5)
SELECT day (Date_of_Journey) AS journey_day, COUNT(*) AS trips
FROM railway
GROUP BY Date_of_Journey
ORDER BY trips DESC


-- Revenue by Month & Class
SELECT month (Date_of_Journey) as journey_month , "Ticket_Class", SUM(Price) AS revenue
FROM railway
GROUP BY month (Date_of_Journey), "Ticket_Class"
ORDER BY month (Date_of_Journey), revenue DESC;

-- Ticket Purchase Day Analysis

SELECT day (Date_of_Journey) as Purchase_Day , COUNT(*) AS trips, SUM(Price) AS revenue
FROM railway
GROUP BY day (Date_of_Journey)
ORDER BY day (Date_of_Journey)


-------------------------------------------------------------------
-------------------- Booking Lead Time & Delay --------------------
-------------------------------------------------------------------

-- Booking Lead Time

SELECT 
    DATEDIFF(day,Date_of_Purchase, Date_of_Journey) AS lead_days,
    COUNT(*) AS trips
FROM railway
GROUP BY DATEDIFF(day,Date_of_Purchase, Date_of_Journey)
ORDER BY lead_days

-- Booking Time vs Delay 

WITH base AS (
    SELECT 
        CAST(DATEDIFF(DAY, Date_of_Purchase, Date_of_Journey) AS FLOAT) AS lead_days,
        delayinmin
    FROM railway
)
SELECT 
    CASE
        WHEN lead_days < 1 THEN '<1 day'
        WHEN lead_days < 3 THEN '1–2 days'
        WHEN lead_days < 7 THEN '3–6 days'
        WHEN lead_days < 14 THEN '1–2 weeks'
        WHEN lead_days < 30 THEN '2–4 weeks'
        WHEN lead_days < 90 THEN '1–3 months'
        ELSE '>3 months'
    END AS lead_bucket,
    ROUND(AVG(delayinmin), 2) AS avg_delay_minutes
FROM base
GROUP BY 
    CASE
        WHEN lead_days < 1 THEN '<1 day'
        WHEN lead_days < 3 THEN '1–2 days'
        WHEN lead_days < 7 THEN '3–6 days'
        WHEN lead_days < 14 THEN '1–2 weeks'
        WHEN lead_days < 30 THEN '2–4 weeks'
        WHEN lead_days < 90 THEN '1–3 months'
        ELSE '>3 months'
    END
ORDER BY lead_bucket

-- Booking Lead Time 

WITH lead AS (
    SELECT 
        CAST(DATEDIFF(DAY, Date_of_Purchase, Date_of_Journey) AS FLOAT) AS lead_days
    FROM railway
)
SELECT 
    CASE
        WHEN lead_days < 1 THEN '<1 day'
        WHEN lead_days < 3 THEN '1–2 days'
        WHEN lead_days < 7 THEN '3–6 days'
        WHEN lead_days < 14 THEN '1–2 weeks'
        WHEN lead_days < 30 THEN '2–4 weeks'
        WHEN lead_days < 90 THEN '1–3 months'
        ELSE '>3 months'
    END AS lead_bucket,
    COUNT(*) AS trips
FROM lead
GROUP BY 
    CASE
        WHEN lead_days < 1 THEN '<1 day'
        WHEN lead_days < 3 THEN '1–2 days'
        WHEN lead_days < 7 THEN '3–6 days'
        WHEN lead_days < 14 THEN '1–2 weeks'
        WHEN lead_days < 30 THEN '2–4 weeks'
        WHEN lead_days < 90 THEN '1–3 months'
        ELSE '>3 months'
    END
ORDER BY lead_bucket



-----------------------------------------------------------------
-------------------- Extra Advanced Insights --------------------
-----------------------------------------------------------------

-- Delay by Departure Time
SELECT 
    DATEPART(HOUR, Departure_Time) AS departure_hour,
    ROUND(AVG(delayinmin), 2) AS avg_delay_minutes,
    COUNT(*) AS trips
FROM railway
GROUP BY DATEPART(HOUR, Departure_Time)
ORDER BY departure_hour

-- Morning vs Evening Trips 
SELECT
    CASE
        WHEN DATEPART(HOUR, Departure_Time) BETWEEN 5 AND 11 THEN 'Morning (05–11)'
        WHEN DATEPART(HOUR, Departure_Time) BETWEEN 12 AND 16 THEN 'Afternoon (12–16)'
        WHEN DATEPART(HOUR, Departure_Time) BETWEEN 17 AND 21 THEN 'Evening (17–21)'
        ELSE 'Night (22–04)'
    END AS day_period,
    COUNT(*) AS trips
FROM railway
GROUP BY
    CASE
        WHEN DATEPART(HOUR, Departure_Time) BETWEEN 5 AND 11 THEN 'Morning (05–11)'
        WHEN DATEPART(HOUR, Departure_Time) BETWEEN 12 AND 16 THEN 'Afternoon (12–16)'
        WHEN DATEPART(HOUR, Departure_Time) BETWEEN 17 AND 21 THEN 'Evening (17–21)'
        ELSE 'Night (22–04)'
    END
ORDER BY trips DESC


-- Payment Method Avg Price 

SELECT 
    [Payment_Method],
    ROUND(AVG(Price), 2) AS avg_price
FROM railway
GROUP BY [Payment_Method]
ORDER BY avg_price DESC

-- Avg Revenue Last 3 Months

WITH last_day AS (
    SELECT MAX(Date_of_Journey) AS max_day FROM railway
),
last_month_start AS (
    SELECT DATEADD(MONTH, -2, DATEFROMPARTS(YEAR(max_day), MONTH(max_day), 1)) AS start_3m
    FROM last_day
),
revenue_by_month AS (
    SELECT 
        FORMAT(Date_of_Journey, 'yyyy-MM') AS ym,
        SUM(Price) AS revenue
    FROM railway
    WHERE Date_of_Journey >= (SELECT start_3m FROM last_month_start)
    GROUP BY FORMAT(Date_of_Journey, 'yyyy-MM')
)
SELECT ROUND(AVG(revenue), 2) AS avg_revenue_last_3_months
FROM revenue_by_month;





select * from railway 