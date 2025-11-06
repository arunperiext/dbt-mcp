{{
    config(
        unique_key='CUSTOMER_PK'
    )
}}

SELECT DISTINCT -- deduplication to resolve issue of > 1 relationship of same customer-parent pair
    c.CUSTOMER_PK,
    p.CUSTOMER_PK AS PARENT_CUSTOMER_PK,
    p.NAME AS PARENT_NAME,
    pt.NAME AS PARENT_CUSTOMER_TYPE
FROM {{ ref('stg_aurora__base_customer') }} c -- take already filtered customers from stg
JOIN {{ source('aurora_customer', 'CUSTOMER_AFFILIATION') }} ca
    ON c.CUSTOMER_PK = ca.CUSTOMER_FK
    AND ca.SYS_IS_DELETED = 0
    AND ca.IS_PRIMARY_PARENT = 1
JOIN  {{ source('aurora_customer', 'CUSTOMER') }} p -- need to pull from source since some columns not in stg
    ON ca.PARENT_CUSTOMER_FK = p.CUSTOMER_PK  
    AND p.SYS_IS_DELETED = 0
LEFT JOIN {{ source('aurora_customer', 'CUSTOMER_TYPE') }} pt
    ON pt.CUSTOMER_TYPE_PK = p.CUSTOMER_TYPE_FK
    AND pt.SYS_IS_DELETED = 0