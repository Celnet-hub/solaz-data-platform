with

fact_omnichannel_sales as (

    select
        units_sold,
        net_revenue_eur
    from {{ ref('fact_omnichannel_sales') }}

),

fct_daily_sku_profitability as (

    select
        total_units_sold,
        total_net_revenue_eur
    from {{ ref('fct_daily_sku_profitability') }}

),

sales_totals as (

    select
        coalesce(sum(units_sold), 0) as total_units,
        coalesce(sum(net_revenue_eur), 0) as total_net_revenue_eur
    from fact_omnichannel_sales

),

profitability_totals as (

    select
        coalesce(sum(total_units_sold), 0) as total_units,
        coalesce(sum(total_net_revenue_eur), 0) as total_net_revenue_eur
    from fct_daily_sku_profitability

)

select
    s.total_units as sales_units,
    p.total_units as profitability_units,
    s.total_net_revenue_eur as sales_net_revenue_eur,
    p.total_net_revenue_eur as profitability_net_revenue_eur
from sales_totals as s
cross join profitability_totals as p
where s.total_units != p.total_units
    or abs(s.total_net_revenue_eur - p.total_net_revenue_eur) > 0.01
