# Table of Contents

### 1.  [About](#About)
### 2.  [Project Structure](#Project-Structure)
### 3.  [Implementation Decisions](#Implementation-Decisions)
  - ### [Materialization](#1-Materialization)
  - ### [Naming convention](#2-Model-naming-convention)
   - ### [Tests](#3-dbt-tests)
### 4.  [Getting Started](#Getting-Started)


# About

The purpose of this ETL is to provide customer data for Target app in Precision AI portal. 
This ETL integrates data from a global source - CDP/Aurora database and country specific sources - such as Customer 360 Analytical Product for Germany.

In terms of technology and tools the pipeline is implemented using dbt - data transformation tool which helps in organising and writing the SQL queries used to pull the data.


# Project Structure
- Models are organized in the `staging`, `intermediate`, and `target` layers following dbt best practices for modularity.
- Reusable SQL logic is placed in `macros/` and referenced via function calls in models.
- Configuration is both managed centrally `dbt_project.yml` and in model yaml files as well.

File structure in the project is organised as below.

```
├── models/                           # SQL models for transformations
│   ├── staging/                      # Staging models for data preparation organised by source
│   │   ├── aurora/                   
│   │   └── c360/                     
│   ├── intermediate/                 # Intermediate transformation models 
│   │   ├── mapping/                  # Cross-domain models for making connections used later in target
│   │   └── union/                    # Models which integrate domain data from all sources
│   ├── target/                       # Final models for queries in target app
├── macros/                           # Reusable SQL macros
├── dbt_project.yml                   # Project configuration and settings
├── profiles.yml                      # Database connection profiles
├── packages.yml                      # Additional dbt packages used in the project
├── requirements.txt                  # Python dependencies
├── .gitignore                        # Git ignore patterns
└── README.md                         # repository documentation
```


- **Staging models**: Prepare source data from different systems (Aurora, C360) & apply transformation - such as JOINs - where necessary.
- **Intermediate models**: Integrate data from different sources - in union sub-layer. Apply business logic and transformations to staging data for further processing - in mapping sub-layer.
- **Target models**: Apply final transformation for optimized query performance.
- **Macros**: Reusable SQL functions for common operations.
- **Source definitions**: YAML files defining external data sources and their schemas.
- **Model configurations**: YAML files containing model-specific settings, tests, and descriptions.

# Implementation decisions

## 1. Materialization

- `staging` layer - default materialization for models is `view`. In certain cases, where complex transformations are applied can also materialize as `incremental table`. For this a unique key definition is required.
- `intermediate` layer - default materialization for models is `view`.  
- `target` layer - materialization of models is TBD, will probably be `table` for optimized query time.

## 2. Model naming convention

- Lowercase, separated with underscore
- Layer & source prefix separated from model name with double underscore
- Staging: `stg_<source>__<name>` example: stg_aurora__customer
- Intermediate: 	
  - `int_union__<name>` example: int_union__newsletter
  - `int_map__<name_1>_<name_2>` example: int_map__customer_product
- Target: TBD.

## 3. dbt tests
In the project we use some of the built-in dbt data tests as well as tests from dbt-utils package. 

The goal of the tests is to ensure that implemented queries give expected results as well as detect errors when modifying query in the future. Additionally they can help in earlier detection of discrepencies coming from source systems.

Default test severity is set to `warn` meaning that in case of test failure it will be logged but it will not stop downstream model execution. In certain cases we override this setting to `error` when for example the number of failing records exceeds a certain threshold. 

Example: the test of uniqueness on `customer_pk` column in  `stg_aurora__customer` model will result in `error` if number of failing records exceeds 1000.

# Getting Started

In this part we are going to explain how to set up your environment to run backend ETL.


* import the project into your IDE
  ```sh
  git clone git@github.com:bayer-int/precisionai-backend-ETL.git
  ```

* Create conda environment and activate it \
(replace `name-of-new-conda-env` with your desired name for the conda env):
  ```sh
  conda create -n <name-of-new-conda-env> python=3.12
  conda activate <name-of-new-conda-env>
  ```

* install packages with pip:
  ```sh
   pip install -r requirements.txt
  ```

* Now, to can check if dbt has been set up properly run:
  ```sh
   dbt debug
  ```

# Implemented business logic

Below we list non-obvious transformations we applied together with description and justification.

| Layer                     | Model                           | Description                                    |Transformation                         |
|---------------------------|---------------------------------|------------------------------------------------|---------------------------------------|
| staging                   | stg_aurora__customer_parent     | Map primary parent of customer.                | Find customer primary parent based on CUSTOMER_AFFILIATION in Aurora, where IS_PRIMARY_PARENT is true. Apply DISTINCT because of multiple affiliation rows between the same customer and primary parent.                                                                                                                                              |                          
| staging                   | stg_aurora__customer_address    | Map primary physical work address of customer. | Finding primary work address is done in two ways depending on customer type: HCP or HCO. <br> </br> For HCOs: Find addresses assigned to customer directly in CUSTOMER_PHYSICAL_ADDRESS table in Aurora. To select just one address a ranking logic is implemented to find the primary one - since marking primary address varies from country to country. Multiple conditions are checked from most to least important: IS_PRIMARY = TRUE, TYPE = 'Primary Professional' and TYPE = 'Professional'. Finally SYS_SRC_MODIFIED_LTS is checked if one row is not selected based on above conditions. <br> </br> For HCPs: Find addresses assigned to customer indirectly - by finding primary parent and picking their primary address from CUSTOMER_PHYSICAL_ADDRESS table in Aurora. To select just one address, the same ranking logic as for HCO addresses is applied. |
| staging                   | stg_c360__segmentation          | Get customer-product segmentation details.     | To get one record per customer-product we apply aggregation to get latest month row -  MAX(PRODUCT_SEGMENT_MONTH) and GROUP BY ALL - since granularity in this table is per month, but we only need latest information. |


