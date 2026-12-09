with

customers as (

    select
        customer_id,
        registration_date,
        customer_tier,
        country_code,
        preferred_language,
        is_active
    from {{ source('postgres', 'customers') }}
    where customer_id is not null

),

renamed as (

    select
        trim(customer_id) as customer_id,
        try_to_date(trim(registration_date), 'yyyy-mm-dd') as registration_date,
        trim(customer_tier) as customer_tier,
        upper(trim(country_code)) as country_code,
        lower(trim(preferred_language)) as preferred_language,
        cast(is_active as boolean) as is_active
    from customers

)

select
    customer_id,
    registration_date,
    customer_tier,
    country_code,
    preferred_language,
    is_active
from renamed
