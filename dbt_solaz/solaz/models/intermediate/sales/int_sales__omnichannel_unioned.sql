with

stg_postgres__orders as (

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
    from {{ ref('stg_postgres__orders') }}

),

stg_google_sheets__wholesale_pos_ledger as (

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
    from {{ ref('stg_google_sheets__wholesale_pos_ledger') }}

),

ecommerce_sales as (

    select
        transaction_id,
        sku_id,
        customer_id,
        transaction_timestamp,
        sales_channel,
        'ecommerce_order' as sales_event_type,
        units_sold,
        gross_revenue_eur,
        promotional_discount_eur,
        shrinkage_writeoff_eur,
        net_revenue_eur,
        cast(null as varchar) as ledger_notes
    from stg_postgres__orders

),

wholesale_pos_sales as (

    select
        transaction_id,
        sku_id,
        customer_id,
        transaction_timestamp,
        sales_channel,
        case
            when lower(coalesce(ledger_notes, '')) like '%wholesale%' then 'b2b_wholesale_order'
            when lower(coalesce(ledger_notes, '')) like '%influencer%' then 'influencer_seeding'
            when lower(coalesce(ledger_notes, '')) like '%write-off%'
                or lower(coalesce(ledger_notes, '')) like '%shrinkage%'
                or lower(coalesce(ledger_notes, '')) like '%discrepancy%' then 'shrinkage_writeoff'
            else 'other_manual_entry'
        end as sales_event_type,
        units_sold,
        gross_revenue_eur,
        promotional_discount_eur,
        shrinkage_writeoff_eur,
        net_revenue_eur,
        ledger_notes
    from stg_google_sheets__wholesale_pos_ledger

),

unioned as (

    select
        transaction_id,
        sku_id,
        customer_id,
        transaction_timestamp,
        sales_channel,
        sales_event_type,
        units_sold,
        gross_revenue_eur,
        promotional_discount_eur,
        shrinkage_writeoff_eur,
        net_revenue_eur,
        ledger_notes
    from ecommerce_sales

    union all

    select
        transaction_id,
        sku_id,
        customer_id,
        transaction_timestamp,
        sales_channel,
        sales_event_type,
        units_sold,
        gross_revenue_eur,
        promotional_discount_eur,
        shrinkage_writeoff_eur,
        net_revenue_eur,
        ledger_notes
    from wholesale_pos_sales

),

final as (

    select
        md5(concat_ws('|', transaction_id, sku_id, customer_id, sales_channel)) as transaction_mapping_key,
        transaction_id,
        sku_id,
        customer_id,
        transaction_timestamp,
        cast(transaction_timestamp as date) as transaction_date,
        sales_channel,
        sales_event_type,
        units_sold,
        gross_revenue_eur,
        promotional_discount_eur,
        shrinkage_writeoff_eur,
        net_revenue_eur,
        ledger_notes
    from unioned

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
from final
