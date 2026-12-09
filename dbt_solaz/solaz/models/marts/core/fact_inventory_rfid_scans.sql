{{
    config(
        materialized='incremental',
        unique_key='scan_id',
        incremental_strategy='merge'
    )
}}

with

int_inventory__rfid_scans_enriched as (

    select
        scan_id,
        sku_id,
        facility_id,
        facility_type,
        scan_timestamp,
        scan_date,
        scan_type,
        rfid_tag_status,
        partition_date
    from {{ ref('int_inventory__rfid_scans_enriched') }}
    {% if is_incremental() %}
    where partition_date >= (
        select coalesce(max(partition_date), cast('1900-01-01' as date))
        from {{ this }}
    )
    {% endif %}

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
    partition_date
from int_inventory__rfid_scans_enriched
