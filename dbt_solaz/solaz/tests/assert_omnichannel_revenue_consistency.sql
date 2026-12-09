with

fact_omnichannel_sales as (

    select
        transaction_mapping_key,
        transaction_id,
        sales_event_type,
        gross_revenue_eur,
        promotional_discount_eur,
        net_revenue_eur
    from {{ ref('fact_omnichannel_sales') }}
    where sales_event_type != 'shrinkage_writeoff'

)

select
    transaction_mapping_key,
    transaction_id,
    sales_event_type,
    gross_revenue_eur,
    promotional_discount_eur,
    net_revenue_eur
from fact_omnichannel_sales
where abs(net_revenue_eur - (gross_revenue_eur - promotional_discount_eur)) > 0.01
