with

stg_s3_rfid__inventory_rfid_scans as (

    select
        scan_id,
        sku_id,
        facility_id,
        scan_timestamp,
        scan_type,
        rfid_tag_status,
        partition_date
    from {{ ref('stg_s3_rfid__inventory_rfid_scans') }}

),

stg_postgres__products as (

    select
        sku_id,
        product_name,
        category
    from {{ ref('stg_postgres__products') }}

),

enriched as (

    select
        scans.scan_id,
        scans.sku_id,
        scans.facility_id,
        case
            when scans.facility_id like 'LOG-%' then 'Logistics Center'
            when scans.facility_id like 'STORE-%' then 'Flagship Store'
            else 'Other Facility'
        end as facility_type,
        scans.scan_timestamp,
        cast(scans.scan_timestamp as date) as scan_date,
        scans.scan_type,
        scans.rfid_tag_status,
        case
            when scans.rfid_tag_status = 'Active' then true
            else false
        end as is_active_tag,
        products.product_name,
        products.category,
        scans.partition_date
    from stg_s3_rfid__inventory_rfid_scans as scans
    left join stg_postgres__products as products
        on scans.sku_id = products.sku_id

)

select
    scan_id,
    sku_id,
    facility_id,
    facility_type,
    scan_timestamp,
    scan_date,
    scan_type,
    rfid_tag_status,
    is_active_tag,
    product_name,
    category,
    partition_date
from enriched
