{% set channel = "'CALL'" %}

SELECT DISTINCT
    eng.ENGAGEMENT_ID AS CALL_ID,
    eng.ACCOUNT_KEY AS CUSTOMER_PK,
    eng.SYS_TENANT AS COUNTRY_CODE,
    eng.ENGAGEMENT_DATE AS CALL_DATE, 
    eng.ENGAGEMENT_STATUS AS CALL_STATUS,
    eng.SUB_CHANNEL AS CALL_TYPE,
    NULL AS CALL_NAME,
    CURRENT_TIMESTAMP() AS SYS_MODIFIED_TS
FROM 
    {{ source('c360_engagement', 'ENGAGEMENT_C360') }} AS eng
WHERE 
    {{ filter_countries(var('c360_countries'), 'eng', 'SYS_TENANT') }}
    AND eng.CHANNEL = {{ channel }}
    AND eng.ACCOUNT_KEY IS NOT NULL
