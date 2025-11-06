{{
    config(
        unique_key='CUSTOMER_PK'
    )
}}

{% set gender_code_map = ({
                        "BY_GEND_F":"Female", "BY_GEND_M": "Male", 
                        "BY_GEND_U": "Unknown", "BY_GEND_UNMAPPED": "Unmapped"}) %}

{% set salutation_code_map = ({
                        "BY_SALU_DOCTOR":"Doctor", "BY_SALU_MISS": "Miss", 
                        "BY_SALU_MR": "Mr.", "BY_SALU_MRS": "Mrs.",
                        "BY_SALU_MS": "Ms.", "BY_SALU_PROFESSO": "Professor",
                        "BY_SALU_UNMAPPED": "Unmapped"}) %}

WITH customers_w_address AS (
    SELECT
        cust.CUSTOMER_PK,
        cust.COUNTRY_CODE,
        cust.FIRST_NAME,
        cust.LAST_NAME,
        cust.SALUTATION,
        cust.IS_HCP,
        cust.HCP_GENDER_CODE,
        cust.PRIMARY_SPECIALTY,
        cust.SECONDARY_SPECIALTY,
        cust.PRIMARY_EMAIL_ADDRESS,
        cust.VEEVA_CRM_ID,
        cust.CUSTOMER_TYPE,
        cust.DATA_SOURCE,
        cust.SYS_MODIFIED_TS,
        ad.CITY,
        ad.STATE
    FROM 
        {{ ref('stg_aurora__base_customer') }} cust
    LEFT JOIN {{ ref('stg_aurora__customer_address') }} ad 
        ON ad.CUSTOMER_PK = cust.CUSTOMER_PK
)

SELECT
    CUSTOMER_PK,
    COUNTRY_CODE,
    FIRST_NAME,
    LAST_NAME,
    NULL AS PREFERRED_NAME,
    {{ map_values(dictionary=gender_code_map, column="HCP_GENDER_CODE") }} AS GENDER,
    {{ map_values(dictionary=salutation_code_map, column="SALUTATION") }} AS SALUTATION,
    IS_HCP AS IS_HCP_FLAG,
    NULL AS language,
    NULL AS ACADEMIC_TITLE,
    NULL AS PROFESSIONAL_TITLE,
    PRIMARY_SPECIALTY,
    SECONDARY_SPECIALTY,
    PRIMARY_EMAIL_ADDRESS,
    VEEVA_CRM_ID,
    CUSTOMER_TYPE,
    NULL AS SPECIAL_QUALIFICATION,
    NULL AS CHANNEL_PREFERENCE,
    NULL AS PRACTICE_TYPE,
    NULL AS WORKPLACE_TYPE,
    NULL AS PAYER_ARCHETYPE,
    NULL AS PAYER_TYPE,
    NULL AS PAYER_SUBTYPE,
    CITY AS ADDRESS_CITY,
    STATE AS ADDRESS_STATE,
    DATA_SOURCE,
    SYS_MODIFIED_TS AS SOURCE_UPDATED_TS
FROM 
    customers_w_address