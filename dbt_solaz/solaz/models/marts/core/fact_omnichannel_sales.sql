with

int_sales__omnichannel_unioned as (

    select
        transaction_mapping_key,
        transaction_id,
        sku_id,
        customer_id,
        transaction_timestamp,
        transaction_date,
        sales_channel,
        sales_event_type,
        units_sold,
        gross_revenue_eur,
        promotional_discount_eur,
        shrinkage_writeoff_eur,
        net_revenue_eur,
        ledger_notes
    from {{ ref('int_sales__omnichannel_unioned') }}

)

select
    transaction_mapping_key,
    transaction_id,
    sku_id,
    customer_id,
    transaction_timestamp,
    transaction_date,
    sales_channel,
    sales_event_type,
    units_sold,
    gross_revenue_eur,
    promotional_discount_eur,
    shrinkage_writeoff_eur,
    net_revenue_eur,
    ledger_notes
from int_sales__omnichannel_unioned
