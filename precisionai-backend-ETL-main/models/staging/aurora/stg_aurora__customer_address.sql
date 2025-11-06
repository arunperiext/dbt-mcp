{{
    config(
        unique_key='CUSTOMER_PK'
    )
}}

-- get addresses of hco-type customers

WITH map_hco_address AS (
SELECT 
    cust.CUSTOMER_PK,
    ad.CUSTOMER_PHYSICAL_ADDRESS_PK,
    ad.STATE,
    ad.CITY,
    ad.TYPE,
    ad.IS_PRIMARY,
    ad.SYS_SRC_MODIFIED_LTS
FROM 
    {{ ref('stg_aurora__base_customer') }} cust 
    JOIN {{ source('aurora_customer', 'CUSTOMER_PHYSICAL_ADDRESS') }} ad
        ON ad.CUSTOMER_FK = cust.CUSTOMER_PK
        AND ad.SYS_IS_DELETED = FALSE
WHERE 
    cust.IS_HCP = FALSE

),

ranked_hco_address AS (
    SELECT 
        CUSTOMER_PK,
        CUSTOMER_PHYSICAL_ADDRESS_PK,
        STATE,
        CITY
    FROM
        map_hco_address ad
   QUALIFY ROW_NUMBER() OVER  -- need to dedup address since veeva allows for multiple addresses per customer & the approach to mark the primary one is not consistent across countries
            (PARTITION BY CUSTOMER_PK
             ORDER BY CASE 
                    WHEN ad.IS_PRIMARY = TRUE THEN 1
                    WHEN ad.TYPE = 'Primary Professional' THEN 2
                    WHEN ad.TYPE = 'Professional' THEN 3
                    ELSE 4
                END,
                ad.SYS_SRC_MODIFIED_LTS DESC) = 1 -- retrieve 'latest' address here if multiple rows pass above conditions
    
),

final_hco_address AS (
SELECT 
    ad.CUSTOMER_PK,
    ad.CUSTOMER_PHYSICAL_ADDRESS_PK,
    ad.STATE,
    ad.CITY
FROM
    ranked_hco_address ad
),

-- get addresses of hcp-type customers

hcp_parents AS (
    SELECT DISTINCT PARENT_CUSTOMER_PK -- need distinct due to one-to-many customer-parent relationship in stg_aurora__customer_parent
    FROM {{ ref('stg_aurora__customer_parent') }} par
    JOIN {{ ref('stg_aurora__base_customer') }} cust 
        ON par.CUSTOMER_PK = cust.CUSTOMER_PK
        AND cust.IS_HCP = TRUE
),

customer_parent_address AS (
SELECT 
    PARENT_CUSTOMER_PK,
    ad.CUSTOMER_PHYSICAL_ADDRESS_PK,
    ad.STATE,
    ad.CITY,
    ad.TYPE,
    ad.IS_PRIMARY,
    ad.SYS_SRC_MODIFIED_LTS
FROM hcp_parents par
JOIN {{ source('aurora_customer', 'CUSTOMER_PHYSICAL_ADDRESS') }} ad
    ON ad.CUSTOMER_FK = par.PARENT_CUSTOMER_PK
    AND ad.SYS_IS_DELETED = FALSE
),


ranked_parent_address AS (
SELECT *
FROM
    customer_parent_address ad
QUALIFY ROW_NUMBER() OVER -- need to dedup address since veeva allows for multiple addresses per customer & the approach to mark the primary one is not consistent across countries
        (PARTITION BY PARENT_CUSTOMER_PK
         ORDER BY 
            CASE 
                WHEN ad.IS_PRIMARY = TRUE THEN 1
                WHEN ad.TYPE = 'Primary Professional' THEN 2
                WHEN ad.TYPE = 'Professional' THEN 3
                ELSE 4
            END,
            ad.SYS_SRC_MODIFIED_LTS DESC) = 1 -- retrieve 'latest' address here if multiple rows pass above conditions
),

final_hcp_address AS (
SELECT 
    cust.CUSTOMER_PK,
    par_ad.CUSTOMER_PHYSICAL_ADDRESS_PK,
    par_ad.STATE,
    par_ad.CITY
FROM {{ ref('stg_aurora__base_customer') }} cust 
JOIN {{ ref('stg_aurora__customer_parent') }} par ON par.CUSTOMER_PK = cust.CUSTOMER_PK
JOIN ranked_parent_address par_ad ON par_ad.PARENT_CUSTOMER_PK = par.PARENT_CUSTOMER_PK
WHERE 
    cust.IS_HCP = TRUE
)

-- combine into one final result
SELECT 
    CUSTOMER_PK,
    CUSTOMER_PHYSICAL_ADDRESS_PK, -- keep this PK for easier comparison with source when debug
    STATE,
    CITY
FROM    
    final_hco_address

UNION

SELECT  
    CUSTOMER_PK,
    CUSTOMER_PHYSICAL_ADDRESS_PK,
    STATE,
    CITY
FROM
    final_hcp_address