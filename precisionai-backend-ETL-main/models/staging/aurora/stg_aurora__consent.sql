WITH aurora_consent AS (
SELECT 
    con.CUSTOMER_PK,
    con.MAIN_IDENTITY_KEY, 
    con.MAIN_IDENTITY_TYPE AS TYPE, 
    con.CUSTOMER_SCOPE, 
    con.MAIN_IDENTITY_VALUE, 
    con.SYS_TENANT, 
    con.CONTROLLER_CODE, 
    con.SYS_DATA_SOURCE,
    cia.ALT_IDENTITY_RECORD_TYPE,
    cia.IDENTITY_TYPE,
    cia.IDENTITY_VALUE,
    MAX(CASE WHEN cia.ALT_IDENTITY_RECORD_TYPE = 'sub_identity' AND cia.IDENTITY_TYPE = 'v2SubscriberKey' THEN cia.IDENTITY_VALUE ELSE NULL END) AS V2SUBSCRIBERKEY,
    MAX(CASE WHEN cia.ALT_IDENTITY_RECORD_TYPE IN ('alias', 'sub_identity') AND cia.IDENTITY_TYPE= 'email' THEN cia.IDENTITY_VALUE ELSE NULL END) AS ALIASES_EMAIL,
    con.GLOBAL_PURPOSE AS CONSENT_RECORD_TYPE,
    con.STATUS AS CONSENT_OPT_TYPE
FROM {{ source('aurora_consent', 'CONSENT') }} AS con
LEFT JOIN {{ source('aurora_consent', 'CONSENT_IDENTITY_ALIAS') }} AS cia
    ON con.MAIN_IDENTITY_KEY = cia.MAIN_IDENTITY_KEY
WHERE 
    {{ filter_countries(var('countries').get(var('region')), column_prefix='con', column_name="SYS_TENANT") }} 
    AND con.MAIN_IDENTITY_VALUE IS NOT NULL
GROUP BY 
    ALL
)

SELECT * FROM aurora_consent