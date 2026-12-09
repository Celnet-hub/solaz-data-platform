with

fact_omnichannel_sales as (

    select
        transaction_date,
        sku_id,
        customer_id,
        sales_channel,
        units_sold,
        gross_revenue_eur,
        promotional_discount_eur,
        shrinkage_writeoff_eur,
        net_revenue_eur
    from {{ ref('fact_omnichannel_sales') }}

),

dim_products as (

    select
        sku_id,
        category,
        manufacturing_cost_eur
    from {{ ref('dim_products') }}

),

dim_customers as (

    select
        customer_id,
        customer_tier
    from {{ ref('dim_customers') }}

),

int_inventory__sku_current_stock as (

    select
        sku_id,
        current_inventory_stock_count
    from {{ ref('int_inventory__sku_current_stock') }}

),

sales_enriched as (

    select
        sales.transaction_date as date,
        sales.sku_id,
        products.category,
        sales.sales_channel,
        coalesce(customers.customer_tier, 'Unknown') as customer_tier,
        sales.units_sold,
        sales.gross_revenue_eur,
        sales.promotional_discount_eur,
        sales.shrinkage_writeoff_eur,
        sales.net_revenue_eur,
        cast(sales.units_sold * products.manufacturing_cost_eur as number(12, 2)) as manufacturing_cost_eur
    from fact_omnichannel_sales as sales
    left join dim_products as products
        on sales.sku_id = products.sku_id
    left join dim_customers as customers
        on sales.customer_id = customers.customer_id

),

daily_aggregated as (

    select
        date,
        sku_id,
        category,
        sales_channel,
        customer_tier,
        sum(units_sold) as total_units_sold,
        cast(sum(gross_revenue_eur) as number(12, 2)) as total_gross_revenue_eur,
        cast(sum(promotional_discount_eur) as number(12, 2)) as total_promotional_discount_eur,
        cast(sum(shrinkage_writeoff_eur) as number(12, 2)) as total_shrinkage_writeoff_eur,
        cast(sum(net_revenue_eur) as number(12, 2)) as total_net_revenue_eur,
        cast(sum(manufacturing_cost_eur) as number(12, 2)) as total_manufacturing_cost_eur
    from sales_enriched
    group by
        date,
        sku_id,
        category,
        sales_channel,
        customer_tier

),

final as (

    select
        md5(
            concat_ws(
                '|',
                cast(agg.date as varchar),
                agg.sku_id,
                agg.sales_channel,
                agg.customer_tier
            )
        ) as daily_sku_profitability_key,
        agg.date,
        agg.sku_id,
        agg.category,
        agg.sales_channel,
        agg.customer_tier,
        agg.total_units_sold,
        agg.total_gross_revenue_eur,
        agg.total_promotional_discount_eur,
        agg.total_shrinkage_writeoff_eur,
        agg.total_net_revenue_eur,
        agg.total_manufacturing_cost_eur,
        cast(agg.total_net_revenue_eur - agg.total_manufacturing_cost_eur as number(12, 2)) as net_profit_eur,
        case
            when agg.total_net_revenue_eur = 0 then null
            else round(
                ((agg.total_net_revenue_eur - agg.total_manufacturing_cost_eur)
                / nullif(agg.total_net_revenue_eur, 0)) * 100,
                2
            )
        end as net_profit_margin_percentage,
        coalesce(stock.current_inventory_stock_count, 0) as current_inventory_stock_count
    from daily_aggregated as agg
    left join int_inventory__sku_current_stock as stock
        on agg.sku_id = stock.sku_id

)

select
    daily_sku_profitability_key,
    date,
    sku_id,
    category,
    sales_channel,
    customer_tier,
    total_units_sold,
    total_gross_revenue_eur,
    total_promotional_discount_eur,
    total_shrinkage_writeoff_eur,
    total_net_revenue_eur,
    total_manufacturing_cost_eur,
    net_profit_eur,
    net_profit_margin_percentage,
    current_inventory_stock_count
from final
