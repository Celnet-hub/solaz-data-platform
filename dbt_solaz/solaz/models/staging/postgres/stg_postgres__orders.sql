with

orders as (

    select
        transaction_id,
        sku_id,
        customer_id,
        transaction_timestamp,
        sales_channel,
        units_sold,
        gross_revenue_eur,
        promotional_discount_eur,
        shrinkage_writeoff_eur,
        net_revenue_eur
    from {{ source('postgres', 'orders') }}
    where transaction_id is not null

),

renamed as (

    select
        trim(transaction_id) as transaction_id,
        upper(trim(sku_id)) as sku_id,
        trim(customer_id) as customer_id,
        try_to_timestamp_ntz(trim(transaction_timestamp)) as transaction_timestamp,
        lower(trim(sales_channel)) as sales_channel,
        cast(coalesce(units_sold, 0) as number(38, 0)) as units_sold,
        cast(coalesce(gross_revenue_eur, 0) as number(12, 2)) as gross_revenue_eur,
        cast(coalesce(promotional_discount_eur, 0) as number(12, 2)) as promotional_discount_eur,
        cast(coalesce(shrinkage_writeoff_eur, 0) as number(12, 2)) as shrinkage_writeoff_eur,
        cast(coalesce(net_revenue_eur, 0) as number(12, 2)) as net_revenue_eur
    from orders

)

select
    transaction_id,
    sku_id,
    customer_id,
    transaction_timestamp,
    sales_channel,
    units_sold,
    gross_revenue_eur,
    promotional_discount_eur,
    shrinkage_writeoff_eur,
    net_revenue_eur
from renamed
