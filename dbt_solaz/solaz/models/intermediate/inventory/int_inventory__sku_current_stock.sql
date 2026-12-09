with

int_inventory__rfid_scans_enriched as (

    select
        sku_id,
        facility_type,
        scan_timestamp,
        rfid_tag_status
    from {{ ref('int_inventory__rfid_scans_enriched') }}

),

aggregated as (

    select
        sku_id,
        sum(case when rfid_tag_status = 'Active' then 1 else 0 end) as current_inventory_stock_count,
        sum(case when rfid_tag_status = 'Sold' then 1 else 0 end) as sold_rfid_tag_count,
        sum(
            case
                when rfid_tag_status = 'Active' and facility_type = 'Logistics Center' then 1
                else 0
            end
        ) as warehouse_active_stock_count,
        sum(
            case
                when rfid_tag_status = 'Active' and facility_type = 'Flagship Store' then 1
                else 0
            end
        ) as boutique_active_stock_count,
        count(*) as total_rfid_scans,
        max(scan_timestamp) as last_scan_timestamp
    from int_inventory__rfid_scans_enriched
    group by sku_id

)

select
    sku_id,
    current_inventory_stock_count,
    sold_rfid_tag_count,
    warehouse_active_stock_count,
    boutique_active_stock_count,
    total_rfid_scans,
    last_scan_timestamp
from aggregated
