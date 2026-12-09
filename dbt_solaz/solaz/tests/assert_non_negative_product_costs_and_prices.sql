with

dim_products as (

    select
        sku_id,
        manufacturing_cost_eur,
        retail_msrp_eur
    from {{ ref('dim_products') }}

)

select
    sku_id,
    manufacturing_cost_eur,
    retail_msrp_eur
from dim_products
where manufacturing_cost_eur < 0
    or retail_msrp_eur < 0
