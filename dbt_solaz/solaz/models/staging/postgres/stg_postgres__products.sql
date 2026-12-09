with

products as (

    select
        sku_id,
        product_name,
        category,
        upcycled_material_type,
        manufacturing_cost_eur,
        retail_msrp_eur
    from {{ source('postgres', 'products') }}
    where sku_id is not null

),

renamed as (

    select
        upper(trim(sku_id)) as sku_id,
        trim(product_name) as product_name,
        trim(category) as category,
        trim(upcycled_material_type) as upcycled_material_type,
        cast(manufacturing_cost_eur as number(12, 2)) as manufacturing_cost_eur,
        cast(retail_msrp_eur as number(12, 2)) as retail_msrp_eur
    from products

)

select
    sku_id,
    product_name,
    category,
    upcycled_material_type,
    manufacturing_cost_eur,
    retail_msrp_eur
from renamed
