with

stg_postgres__customers as (

    select
        customer_id,
        registration_date,
        customer_tier,
        country_code,
        preferred_language,
        is_active
    from {{ ref('stg_postgres__customers') }}

)

select
    customer_id,
    registration_date,
    customer_tier,
    country_code,
    preferred_language,
    is_active
from stg_postgres__customers
