{{ config(
    unique_key='NEWSLETTER_SEND_PK'
) }}

WITH base AS (
    SELECT 
        NEWSLETTER_SEND_PK,
        ACCOUNT_KEY,
        CUSTOMER_PK,
        COUNTRY_CODE,
        NEWSLETTER_EMAIL_SUBJECT,
        JOURNEY_ID,
        JOURNEY_CREATED_DATETIME_CST,
        JOURNEY_ACTIVATED_DATETIME_CST,
        SYS_MODIFIED_TS,
        CASE WHEN UPPER(IS_EMAIL_SEND_SUCCESSFUL) = 'TRUE'
             THEN 'Sent' ELSE 'Fail' END AS SEND_STATUS
    FROM {{ source('aurora_newsletter', 'NEWSLETTER_SEND') }} 
    WHERE NOT {{ filter_countries(var('c360_countries'), '') }}
),

open_first AS (
    SELECT 
        NEWSLETTER_SEND_PK,
        NEWSLETTER_OPEN_PK
    FROM {{ source('aurora_newsletter', 'NEWSLETTER_OPEN') }}
    WHERE ACTIVITY_RANK = 1
    -- activity rank represents number of time newsletter open took place
),

click_first AS (
    SELECT 
        NEWSLETTER_SEND_PK,
        NEWSLETTER_CLICK_PK
    FROM {{ source('aurora_newsletter', 'NEWSLETTER_CLICK') }}
    WHERE ACTIVITY_RANK = 1
    -- activity rank represents number of time newsletter click took place
),

bounce_first AS (
    SELECT NEWSLETTER_SEND_PK
    FROM {{ source('aurora_newsletter', 'NEWSLETTER_BOUNCE') }}
)

-- Send / Failed (directly from base)
SELECT 
    b.ACCOUNT_KEY,
    b.CUSTOMER_PK,
    b.COUNTRY_CODE,
    b.NEWSLETTER_EMAIL_SUBJECT AS ACTIVITY_NAME,
    b.JOURNEY_ID,
    b.SEND_STATUS AS ACTIVITY_STATUS,
    b.JOURNEY_CREATED_DATETIME_CST AS JOURNEY_CREATED_DATE,
    b.JOURNEY_ACTIVATED_DATETIME_CST AS JOURNEY_LAST_PUBLISHED_DATE,
    NULL AS THERAPEUTIC_AREA,
    b.SYS_MODIFIED_TS
FROM base b

UNION ALL

-- Opened
SELECT
    b.ACCOUNT_KEY,
    b.CUSTOMER_PK,
    b.COUNTRY_CODE,
    b.NEWSLETTER_EMAIL_SUBJECT,
    b.JOURNEY_ID,
    'Open',
    b.JOURNEY_CREATED_DATETIME_CST,
    b.JOURNEY_ACTIVATED_DATETIME_CST,
    NULL,
    b.SYS_MODIFIED_TS
FROM base b
JOIN open_first o ON b.NEWSLETTER_SEND_PK = o.NEWSLETTER_SEND_PK

UNION ALL

-- Clicked
SELECT
    b.ACCOUNT_KEY,
    b.CUSTOMER_PK,
    b.COUNTRY_CODE,
    b.NEWSLETTER_EMAIL_SUBJECT,
    b.JOURNEY_ID,
    'Click',
    b.JOURNEY_CREATED_DATETIME_CST,
    b.JOURNEY_ACTIVATED_DATETIME_CST,
    NULL,
    b.SYS_MODIFIED_TS
FROM base b
JOIN click_first c ON b.NEWSLETTER_SEND_PK = c.NEWSLETTER_SEND_PK

UNION ALL

-- Bounced
SELECT
    b.ACCOUNT_KEY,
    b.CUSTOMER_PK,
    b.COUNTRY_CODE,
    b.NEWSLETTER_EMAIL_SUBJECT,
    b.JOURNEY_ID,
    'Bounce',
    b.JOURNEY_CREATED_DATETIME_CST,
    b.JOURNEY_ACTIVATED_DATETIME_CST,
    NULL,
    b.SYS_MODIFIED_TS
FROM base b
JOIN bounce_first bo ON b.NEWSLETTER_SEND_PK = bo.NEWSLETTER_SEND_PK
