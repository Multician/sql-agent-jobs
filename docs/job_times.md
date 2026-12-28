# SQL Agent Job Schedule (24-Hour View)

```mermaid
timeline
    title SQL Agent Jobs - Daily Schedule
    section Overnight (0000-0559)
        0001 : DatabaseBackup - USER_DATABASES - FULL
             : Set Inv Costing Dates
             : Set Labor Costing Dates
        0015 : GmMatrixAutoReCalc
        0050 : DatabaseIntegrityCheck
        0100 : Update ind_inventory_detail with bulk items
             : Drop Tmp Tables
        0200 : Dashboard Batch Processing
        0400 : Trim IBP_Stats
        0450 : Execute sp_update_jobcore_apu_id
    section Afternoon (1200-1759)
        1700 : Disable jobCORE Users Disabled in AD
    section Evening (1800-2359)
        2300 : DatabaseBackup - SYSTEM_DATABASES - FULL
```
```mermaid
timeline
    title SQL Agent Jobs - Day Schedule
    section Business Day Two
        2145 : Close & Post Inventory Count
        2400 : Close Invoice Period
    section Business Day Three
        0100 : Open Count
        1700 : Close AR period
    section Day Six
        2330 : Update jobCORE ZIP TAX

```

```mermaid
timeline
    title SQL Agent Jobs - Sunday Maintenance
    section Every Sunday
        1200 : IndexOptimize - USER_DATABASES
```
