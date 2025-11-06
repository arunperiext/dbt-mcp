{{
    config(
        unique_key='CUSTOMER_PK'
    )
}}

WITH source_customer AS (
    SELECT 
        CUSTOMER_PK,
        HCP_FIRST_NAME,
        HCP_LAST_NAME,
        HCP_SALUTATION,
        IS_HCP,
        CUSTOMER_TYPE_FK,
        HCP_GENDER_CODE,
        SYS_DATA_SOURCE,
        COUNTRY_CODE,
        SYS_MODIFIED_TS
    FROM 
        {{ source('aurora_customer', 'CUSTOMER') }} cust
    WHERE  
        cust.SYS_IS_DELETED = '0'
        AND NOT {{ filter_countries(var('countries_alt_customer_src'), 'cust') }} -- exclude countries that use non-aurora source for customer data
    {% if is_incremental() %}
        AND cust.SYS_MODIFIED_TS > (SELECT COALESCE(MAX(this.SYS_MODIFIED_TS), '1900-01-01') FROM {{ this }} as this)
    {% endif %}

),

customer_map_type AS (
SELECT 
    cust.CUSTOMER_PK,
    cust_typ.NAME AS CUSTOMER_TYPE
FROM 
    source_customer cust
    JOIN {{ source('aurora_customer', 'CUSTOMER_TYPE') }} cust_typ 
        ON  cust_typ.CUSTOMER_TYPE_PK = cust.CUSTOMER_TYPE_FK
        AND cust_typ.SYS_IS_DELETED = '0'
),

customer_map_email AS (
SELECT 
    cust.CUSTOMER_PK,
    email.VALUE AS PRIMARY_EMAIL_ADDRESS
FROM 
    source_customer cust
    JOIN {{ source('aurora_customer', 'CUSTOMER_COMMUNICATION_CHANNEL') }} email 
        ON  email.CUSTOMER_FK = cust.CUSTOMER_PK
        AND email.TYPE = 'primary_email'
        AND email.SYS_IS_DELETED = '0'
),

customer_map_crm_id AS (
SELECT 
    cust.CUSTOMER_PK,
    cust_iden.VALUE AS VEEVA_CRM_ID
FROM 
    source_customer cust
    JOIN {{ source('aurora_customer', 'CUSTOMER_IDENTIFIER') }} cust_iden 
        ON  cust_iden.CUSTOMER_FK = cust.CUSTOMER_PK
        AND cust_iden.TYPE = 'veeva_crm_id'
        AND cust_iden.SYS_IS_DELETED = '0'
),

customer_map_specialty AS (
SELECT
    cust.CUSTOMER_PK,
    MAX(CASE WHEN cust_spec.TYPE = 'primary' THEN spec.NAME END) AS PRIMARY_SPECIALTY,
    MAX(CASE WHEN cust_spec.TYPE = 'secondary' THEN spec.NAME END) AS SECONDARY_SPECIALTY
FROM 
    source_customer cust
    JOIN {{ source('aurora_customer', 'CUSTOMER_SPECIALTY') }} cust_spec 
        ON cust_spec.CUSTOMER_FK = cust.CUSTOMER_PK
        AND cust_spec.SYS_IS_DELETED = '0'
        AND cust_spec.TYPE IN ('primary', 'secondary')
    JOIN {{ source('aurora_customer', 'SPECIALTY') }} spec 
        ON cust_spec.SPECIALTY_FK = spec.SPECIALTY_PK
        AND spec.SYS_IS_DELETED = '0'
    GROUP BY 
        cust.CUSTOMER_PK
),

customer_final AS (
    SELECT
        cust.CUSTOMER_PK,
        cust.COUNTRY_CODE,
        cust.HCP_FIRST_NAME,
        cust.HCP_LAST_NAME,
        cust.HCP_SALUTATION,
        cust.IS_HCP,
        cust.HCP_GENDER_CODE,
        cust.SYS_DATA_SOURCE,
        cust.SYS_MODIFIED_TS,
        map_spec.PRIMARY_SPECIALTY,
        map_spec.SECONDARY_SPECIALTY,
        map_email.PRIMARY_EMAIL_ADDRESS,
        map_id.VEEVA_CRM_ID,
        map_type.CUSTOMER_TYPE
    FROM 
        source_customer cust
    LEFT JOIN customer_map_specialty map_spec 
        ON map_spec.CUSTOMER_PK = cust.CUSTOMER_PK
    LEFT JOIN customer_map_email map_email 
        ON map_email.CUSTOMER_PK = cust.CUSTOMER_PK 
    LEFT JOIN customer_map_crm_id map_id 
        ON map_id.CUSTOMER_PK = cust.CUSTOMER_PK 
    LEFT JOIN customer_map_type map_type
        ON map_type.CUSTOMER_PK = cust.CUSTOMER_PK
)

SELECT 
    CUSTOMER_PK,
    COUNTRY_CODE,
    VEEVA_CRM_ID,
    HCP_FIRST_NAME AS FIRST_NAME,
    HCP_LAST_NAME AS LAST_NAME,
    HCP_SALUTATION AS SALUTATION,
    IS_HCP,
    HCP_GENDER_CODE,
    PRIMARY_EMAIL_ADDRESS,
    CUSTOMER_TYPE,
    PRIMARY_SPECIALTY,
    SECONDARY_SPECIALTY,
    SYS_DATA_SOURCE AS DATA_SOURCE,
    SYS_MODIFIED_TS
FROM  
    customer_final