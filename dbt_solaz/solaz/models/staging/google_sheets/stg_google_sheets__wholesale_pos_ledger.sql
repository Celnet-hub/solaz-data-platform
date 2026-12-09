with

wholesale_pos_ledger as (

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
        net_revenue_eur,
        notes
    from {{ source('google_sheets', 'wholesale_pos_ledger') }}
    where transaction_id is not null

),

renamed as (

    select
        trim(transaction_id) as transaction_id,
        upper(trim(sku_id)) as sku_id,
        trim(customer_id) as customer_id,
        try_to_timestamp_ntz(trim(transaction_timestamp)) as transaction_timestamp,
        lower(trim(sales_channel)) as sales_channel,
        coalesce(try_to_number(trim(units_sold), 38, 0), 0) as units_sold,
        coalesce(try_to_number(trim(gross_revenue_eur), 12, 2), 0) as gross_revenue_eur,
        coalesce(try_to_number(trim(promotional_discount_eur), 12, 2), 0) as promotional_discount_eur,
        coalesce(try_to_number(trim(shrinkage_writeoff_eur), 12, 2), 0) as shrinkage_writeoff_eur,
        coalesce(try_to_number(trim(net_revenue_eur), 12, 2), 0) as net_revenue_eur,
        trim(notes) as ledger_notes
    from wholesale_pos_ledger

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
    net_revenue_eur,
    ledger_notes
from renamed
