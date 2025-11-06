{% set channel = "'NEWSLETTER'" %}  

WITH aggregated_newsletter AS (
    SELECT
        eng.ACCOUNT_KEY,
        eng.SYS_TENANT AS COUNTRY_CODE,
        eng.ENGAGEMENT_ID,
        eng.ENGAGEMENT_DATE,
        MAX(CASE WHEN eng.ENGAGEMENT_STATUS = 'Bounced' THEN 'Bounce' ELSE 'NULL' END) AS BOUNCE_STATUS,
        MAX(CASE WHEN eng.REACHED_FLAG = TRUE THEN 'Sent' END) AS SENT_STATUS,
        MAX(CASE WHEN eng.EMAIL_CLICKED_FLAG = TRUE THEN 'Click' END) AS CLICK_STATUS,
        MAX(CASE WHEN eng.EMAIL_OPENED_FLAG = TRUE THEN 'Open' END) AS OPEN_STATUS
    FROM
        {{ source('c360_engagement', 'ENGAGEMENT_C360') }} AS eng
    WHERE
        {{ filter_countries(var('c360_countries'), 'eng', 'SYS_TENANT') }}
        AND eng.CHANNEL = {{ channel}}
        AND eng.ACCOUNT_KEY IS NOT NULL
    GROUP BY
        eng.ACCOUNT_KEY,
        eng.SYS_TENANT,
        eng.ENGAGEMENT_ID,
        eng.ENGAGEMENT_DATE
),
newsleter_content AS (
    SELECT
        nc.EMAIL_SENT_ID,
        EMAIL_JOURNEY_ID AS JOURNEY_ID,
        nc.ACCOUNT_KEY,
        MAX(nc.EMAIL_SUBJECT_LINE) AS ACTIVITY_NAME
    FROM {{ source('c360_engagement', 'NEWSLETTER_CONTENT_C360') }} AS nc
    GROUP BY EMAIL_SENT_ID, ACCOUNT_KEY
),
joined_data AS (
    SELECT 
        an.ACCOUNT_KEY,
        NULL AS CUSTOMER_PK,
        an.COUNTRY_CODE,
        cn.ACTIVITY_NAME,
        cn.JOURNEY_ID,
        an.ENGAGEMENT_DATE, 
        NULL AS JOURNEY_LAST_PUBLISHED_DATE,
        NULL AS THERAPEUTIC_AREA,
        CURRENT_TIMESTAMP() AS SYS_MODIFIED_TS,
        an.BOUNCE_STATUS,
        an.SENT_STATUS,
        an.CLICK_STATUS,
        an.OPEN_STATUS
    FROM aggregated_newsletter AS an
    JOIN newsleter_content AS cn
      ON an.ENGAGEMENT_ID = cn.EMAIL_SENT_ID 
     AND an.ACCOUNT_KEY = cn.ACCOUNT_KEY
)
SELECT 
    ACCOUNT_KEY,
    NULL AS CUSTOMER_PK,
    COUNTRY_CODE,
    ACTIVITY_NAME,
    JOURNEY_ID,
    ACTIVITY_STATUS,
    JOURNEY_CREATED_DATE, 
    NULL AS JOURNEY_LAST_PUBLISHED_DATE,
    NULL AS THERAPEUTIC_AREA,
    CURRENT_TIMESTAMP() AS SYS_MODIFIED_TS
FROM joined_data
UNPIVOT (
    ACTIVITY_STATUS FOR status_type IN (SENT_STATUS, CLICK_STATUS, OPEN_STATUS) -- splitting multiple status column from above CTE in to seprate rows
)
