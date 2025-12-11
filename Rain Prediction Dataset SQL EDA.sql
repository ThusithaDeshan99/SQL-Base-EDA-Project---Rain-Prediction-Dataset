SELECT * FROM
rain_pred_dataset_cleaned;

SELECT COUNT(*) FROM rain_pred_dataset_cleaned;

SELECT 
    COLUMN_NAME, 
    DATA_TYPE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'rain_pred_dataset_cleaned';

#Missing Data Analysis

SELECT 
    SUM(CASE WHEN temp IS NULL THEN 1 END) AS missing_temp,
    SUM(CASE WHEN pressure IS NULL THEN 1 END) AS missing_pressure,
    SUM(CASE WHEN humidity IS NULL THEN 1 END) AS missing_humidity,
    SUM(CASE WHEN clouds IS NULL THEN 1 END) AS missing_clouds,
    SUM(CASE WHEN wind_speed IS NULL THEN 1 END) AS missing_wind_speed,
    SUM(CASE WHEN city IS NULL THEN 1 END) AS missing_city
FROM rain_pred_dataset_cleaned;

SELECT 
    (SUM(CASE WHEN temp IS NULL THEN 1 END) / COUNT(*))*100 AS pct_temp_missing,
    (SUM(CASE WHEN pressure IS NULL THEN 1 END) / COUNT(*))*100 AS pct_pressure_missing
FROM rain_pred_dataset_cleaned;

# Summary

SELECT 
    MIN(temp) AS min_temp,
    MAX(temp) AS max_temp,
    AVG(temp) AS avg_temp,
    STDDEV(temp) AS std_temp
FROM rain_pred_dataset_cleaned;

# Duplicate Analysis

SELECT dt_txt, hour, city, COUNT(*) AS frequency
FROM rain_pred_dataset_cleaned
GROUP BY dt_txt, hour, city
HAVING COUNT(*) > 1;

# Date time analysis

SELECT 
    month,
    COUNT(*) AS total_records
FROM (
    SELECT EXTRACT(MONTH FROM dt_txt) AS month
    FROM rain_pred_dataset_cleaned
) AS sub
GROUP BY month
ORDER BY month;

SELECT 
    hour,
    COUNT(*) AS count_per_hour
FROM rain_pred_dataset_cleaned
GROUP BY hour
ORDER BY hour;

select * from
rain_pred_dataset_cleaned;

# City analysis

SELECT city, COUNT(*) AS rows_per_city
FROM rain_pred_dataset_cleaned
GROUP BY city
ORDER BY rows_per_city DESC;

SELECT 
    city,
    AVG(temp) AS avg_temp,
    AVG(humidity) AS avg_humidity,
    AVG(pressure) AS avg_pressure,
    AVG(wind_speed) AS avg_wind_speed
FROM rain_pred_dataset_cleaned
GROUP BY city;

# Count rain vs no rain and raining probability analysis

SELECT 
    label_rain_24h,
    COUNT(*) AS total
FROM rain_pred_dataset_cleaned
GROUP BY label_rain_24h;

SELECT 
    (SUM(CASE WHEN label_rain_24h = 1 THEN 1 END) / COUNT(*)) * 100 AS rain_probability
FROM rain_pred_dataset_cleaned;

# Temperature distribution

SELECT 
    CASE 
        WHEN temp < 10 THEN '<10'
        WHEN temp BETWEEN 10 AND 20 THEN '10-20'
        WHEN temp BETWEEN 20 AND 30 THEN '20-30'
        ELSE '>30'
    END AS temp_range,
    COUNT(*) AS count_range
FROM rain_pred_dataset_cleaned
GROUP BY temp_range
ORDER BY temp_range;

# Temperature vs humidity

SELECT 
    ROUND(temp, 0) AS temp_bucket,
    AVG(humidity) AS avg_humidity
FROM rain_pred_dataset_cleaned
GROUP BY temp_bucket
ORDER BY temp_bucket;

# Weather features vs rain

SELECT 
    label_rain_24h,
    AVG(temp) AS avg_temp,
    AVG(humidity) AS avg_humidity,
    AVG(wind_speed) AS avg_wind_speed
FROM rain_pred_dataset_cleaned
GROUP BY label_rain_24h;

# Multivariate analysis - correlation calculatin

SELECT 
    (
        SUM((temp - (SELECT AVG(temp) FROM rain_pred_dataset_cleaned)) * 
            (label_rain_24h - (SELECT AVG(label_rain_24h) FROM rain_pred_dataset_cleaned)))
        /
        (SQRT(SUM(POW(temp - (SELECT AVG(temp) FROM rain_pred_dataset_cleaned), 2))) *
         SQRT(SUM(POW(label_rain_24h - (SELECT AVG(label_rain_24h) FROM rain_pred_dataset_cleaned), 2))))
    ) AS corr_temp_rain,

    (
        SUM((humidity - (SELECT AVG(humidity) FROM rain_pred_dataset_cleaned)) * 
            (label_rain_24h - (SELECT AVG(label_rain_24h) FROM rain_pred_dataset_cleaned)))
        /
        (SQRT(SUM(POW(humidity - (SELECT AVG(humidity) FROM rain_pred_dataset_cleaned), 2))) *
         SQRT(SUM(POW(label_rain_24h - (SELECT AVG(label_rain_24h) FROM rain_pred_dataset_cleaned), 2))))
    ) AS corr_humidity_rain,

    (
        SUM((wind_speed - (SELECT AVG(wind_speed) FROM rain_pred_dataset_cleaned)) * 
            (label_rain_24h - (SELECT AVG(label_rain_24h) FROM rain_pred_dataset_cleaned)))
        /
        (SQRT(SUM(POW(wind_speed - (SELECT AVG(wind_speed) FROM rain_pred_dataset_cleaned), 2))) *
         SQRT(SUM(POW(label_rain_24h - (SELECT AVG(label_rain_24h) FROM rain_pred_dataset_cleaned), 2))))
    ) AS corr_wind_rain,

    (
        SUM((clouds - (SELECT AVG(clouds) FROM rain_pred_dataset_cleaned)) * 
            (label_rain_24h - (SELECT AVG(label_rain_24h) FROM rain_pred_dataset_cleaned)))
        /
        (SQRT(SUM(POW(clouds - (SELECT AVG(clouds) FROM rain_pred_dataset_cleaned), 2))) *
         SQRT(SUM(POW(label_rain_24h - (SELECT AVG(label_rain_24h) FROM rain_pred_dataset_cleaned), 2))))
    ) AS corr_clouds_rain

FROM rain_pred_dataset_cleaned;

# Time-Series Analysis

SELECT 
    DATE(dt_txt) AS date,
    AVG(temp) AS avg_daily_temp
FROM rain_pred_dataset_cleaned
GROUP BY date
ORDER BY date;

SELECT 
    DATE(dt_txt) AS date,
    SUM(label_rain_24h) AS total_rain_events
FROM rain_pred_dataset_cleaned
GROUP BY date
ORDER BY date;

# Outlier detection

WITH ordered AS (
    SELECT 
        temp,
        ROW_NUMBER() OVER (ORDER BY temp) AS rn,
        COUNT(*) OVER () AS total_rows
    FROM rain_pred_dataset_cleaned
),
percentiles AS (
    SELECT
        (SELECT temp FROM ordered WHERE rn = FLOOR(0.25 * total_rows)) AS Q1,
        (SELECT temp FROM ordered WHERE rn = FLOOR(0.75 * total_rows)) AS Q3
)
SELECT * FROM percentiles;

WITH ordered AS (
    SELECT 
        temp,
        ROW_NUMBER() OVER (ORDER BY temp) AS rn,
        COUNT(*) OVER () AS total_rows
    FROM rain_pred_dataset_cleaned
),
percentiles AS (
    SELECT
        (SELECT temp FROM ordered WHERE rn = FLOOR(0.25 * total_rows)) AS Q1,
        (SELECT temp FROM ordered WHERE rn = FLOOR(0.75 * total_rows)) AS Q3
)
SELECT *
FROM rain_pred_dataset_cleaned
WHERE temp < (SELECT Q1 - 1.5 * (Q3 - Q1) FROM percentiles)
   OR temp > (SELECT Q3 + 1.5 * (Q3 - Q1) FROM percentiles);
   
SELECT * FROM
rain_pred_dataset_cleaned;
