WITH c360_consent AS (
SELECT 
    con.ACCOUNT_KEY AS CUSTOMER_PK,
    con.MAIN_IDENTITY_KEY, 
    con.MAIN_IDENTITY_TYPE AS TYPE, 
    con.CUSTOMER_SCOPE, 
    con.ACCOUNT_VEEVA_CRM_ID AS VEEVA_ID, 
    con.SYS_TENANT, 
    con.CONTROLLER_CODE, 
    NULL AS SYS_DATA_SOURCE,
    con.ALT_IDENTITY_RECORD_TYPE,
    con.IDENTITY_TYPE,
    NULL AS IDENTITY_VALUE,
    NULL AS V2SUBSCRIBERKEY, 
    con.EMAIL_ADDRESS AS ALIASES_EMAIL,
    con.GLOBAL_PURPOSE AS CONSENT_RECORD_TYPE,
    CASE
        WHEN con.CONSENT_STATUS IN ('New Consent', 'Rolled Over Consent') THEN 'Active'
        WHEN con.CONSENT_STATUS = 'Expired Consent' THEN 'Inactive'
        ELSE NULL 
    END AS CONSENT_OPT_TYPE
FROM {{ source('c360_consent', 'CONSENT_C360') }} AS con
WHERE 
    {{ filter_countries(var('c360_countries'), column_prefix='con', column_name="SYS_TENANT") }}
    AND con.ACCOUNT_VEEVA_CRM_ID IS NOT NULL 
GROUP BY 
    ALL
)

SELECT * FROM c360_consent