with

inventory_rfid_scans_ext as (

    select
        partition_date,
        value
    from {{ source('s3_rfid', 'inventory_rfid_scans_ext') }}
    where value is not null
        and value:scan_id is not null

),

parsed as (

    select
        trim(value:scan_id::varchar) as scan_id,
        upper(trim(value:sku_id::varchar)) as sku_id,
        upper(trim(value:facility_id::varchar)) as facility_id,
        try_to_timestamp_ntz(trim(value:scan_timestamp::varchar)) as scan_timestamp,
        trim(value:scan_type::varchar) as scan_type,
        trim(value:rfid_tag_status::varchar) as rfid_tag_status,
        partition_date
    from inventory_rfid_scans_ext

)

select
    scan_id,
    sku_id,
    facility_id,
    scan_timestamp,
    scan_type,
    rfid_tag_status,
    partition_date
from parsed
