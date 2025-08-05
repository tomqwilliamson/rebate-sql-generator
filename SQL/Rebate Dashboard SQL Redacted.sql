-------------------------------------------------------------------------------------
-- Contract: BH-CA-013 (Redacted Customer)
-- Rebate 1: Unit-Based Volumes 

WITH BH_CA_013_aggregated_data AS (
    SELECT
        CASE
        WHEN MONTH(AUTHORIZED_DATE_AND_TIME) BETWEEN 1 AND 6 THEN 
            TO_DATE(YEAR(AUTHORIZED_DATE_AND_TIME) || '-01-01')
        ELSE 
            TO_DATE(YEAR(AUTHORIZED_DATE_AND_TIME) || '-07-01')
    END AS MEASURE_PERIOD,
        SUM(ORDERED_QUANTITY)  AS TOTAL_ORDERED
    FROM
        BRONZE.PREMIER.PO_HISTORY_ITEMS
    WHERE RECEIVING_STATUS_DESCRIPTION = 'Fully Received'
        AND INVOICE_MATCH_STATUS_DESCRIPTION = 'Matched'
        AND AUTHORIZED_DATE_AND_TIME >= '2024-02-25' 
        AND AUTHORIZED_DATE_AND_TIME <= '2027-02-24' 
        AND (PREMIER_MANUFACTURER_ITEM_NUMBER in (
            'WMFLXPERPROC',
            'WMFLXFXDACCPERPROC',
            'M635WU50200',
            'M635WU50240',
            'M635WU50270',
            'M635WU50310',
            'M635WU50350',
            'M635TU80010',
            'M635TU80020',
            'M635TU90050')
            OR ERP_ITEM_NUMBER in (
            '800005719',
            '800005720',
            '800005721',
            '800005722',
            '800005723',
            '800005724',
            '800012424',
            '800012425',
            '800063327'))
    GROUP BY
        MEASURE_PERIOD
),
BH_CA_013_rebate_tiers AS (
    SELECT
        MEASURE_PERIOD,
        TOTAL_ORDERED,
        CASE
            WHEN TOTAL_ORDERED >= 96 THEN 'Tier 4'
            WHEN TOTAL_ORDERED >= 72 THEN 'Tier 3'
            WHEN TOTAL_ORDERED >= 48 THEN 'Tier 2'
            WHEN TOTAL_ORDERED >= 24 THEN 'Tier 1'
            ELSE 'No Tier'
        END AS REBATE_TIER,
        CASE
            WHEN TOTAL_ORDERED >= 96 THEN 3000 * TOTAL_ORDERED -- Tier 4 rebate
            WHEN TOTAL_ORDERED >= 72 THEN 2500 * TOTAL_ORDERED -- Tier 3 rebate
            WHEN TOTAL_ORDERED >= 48 THEN 2000 * TOTAL_ORDERED -- Tier 2 rebate
            WHEN TOTAL_ORDERED >= 24 THEN 1000 * TOTAL_ORDERED -- Tier 1 rebate
            ELSE 0 -- No rebate for items below Tier 1
        END AS rebate_amount
    FROM
        BH_CA_013_aggregated_data
),

BH_CA_013_expected_rebate as (
SELECT
    'BH-CA-013' as CONTRACT_NUMBER,
    'Semi-Annual' as REBATE_FREQUENCY,
    'Unit-Based' as REBATE_PRIMARY_TYPE,
    '2020-11-23' as CONTRACT_START_DATE,
    '2027-02-24' as CONTRACT_END_DATE,
    '2024-02-25' as REBATE_START_DATE,
    '2027-02-24' as REBATE_END_DATE,
    CASE 
        WHEN CURRENT_DATE > CONTRACT_END_DATE THEN 'No'
        WHEN CURRENT_DATE < CONTRACT_START_DATE THEN 'No'
        ELSE 'Yes'
    END as CONTRACT_ACTIVE_STATUS,
    CASE 
        WHEN CURRENT_DATE > REBATE_END_DATE THEN 'No'
        WHEN CURRENT_DATE < REBATE_START_DATE THEN 'No'
        ELSE 'Yes'
    END as REBATE_ACTIVE_STATUS,
    MEASURE_PERIOD,
    REBATE_TIER,
    TOTAL_ORDERED,
    REBATE_AMOUNT
FROM
    BH_CA_013_rebate_tiers
),

----------------------------------------------------------------------------------------------------
-- Contract: BH-CA-013 (Redacted Customer CRM & IC Spend Rebate)
-- Rebate 2: $1,000 per PPB if $864,092 threshold met on CRM & IC purchases


BH_CA_013_aggregated_data_committment AS (
    SELECT
        CASE
        WHEN MONTH(AUTHORIZED_DATE_AND_TIME) BETWEEN 1 AND 6 THEN 
            TO_DATE(YEAR(AUTHORIZED_DATE_AND_TIME) || '-01-01')
        ELSE 
            TO_DATE(YEAR(AUTHORIZED_DATE_AND_TIME) || '-07-01')
    END AS MEASURE_PERIOD,
        SUM(INVOICED_QUANTITY)  AS TOTAL_ORDERED,
        SUM(INVOICED_AMOUNT) as TOTAL_INVOICED_AMOUNT
    FROM
        BRONZE.PREMIER.PO_HISTORY_ITEMS
    WHERE RECEIVING_STATUS_DESCRIPTION = 'Fully Received'
        AND INVOICE_MATCH_STATUS_DESCRIPTION = 'Matched'
        AND AUTHORIZED_DATE_AND_TIME >= '2024-02-25' 
        AND AUTHORIZED_DATE_AND_TIME <= '2027-02-24' 
        AND (PREMIER_MANUFACTURER_ITEM_NUMBER in (
            'WMFLXPERPROC',
            'WMFLXFXDACCPERPROC',
            'M635WU50200',
            'M635WU50240',
            'M635WU50270',
            'M635WU50310',
            'M635WU50350',
            'M635TU80010',
            'M635TU80020',
            'M635TU90050')
            OR ERP_ITEM_NUMBER in (
            '800005719',
            '800005720',
            '800005721',
            '800005722',
            '800005723',
            '800005724',
            '800012424',
            '800012425',
            '800063327'))
    GROUP BY
        MEASURE_PERIOD
),
BH_CA_013_rebate_tiers_committment AS (
    SELECT
        MEASURE_PERIOD,
        TOTAL_ORDERED,
        TOTAL_INVOICED_AMOUNT,
        CASE WHEN TOTAL_INVOICED_AMOUNT >= 864092 THEN 'Threshold Met' ELSE 'Not Eligible' END AS rebate_tier,
        CASE WHEN TOTAL_INVOICED_AMOUNT >= 864092 THEN TOTAL_ORDERED * 1000 ELSE 0 END AS rebate_amount,
    FROM
        BH_CA_013_aggregated_data_committment
),

BH_CA_013_expected_rebate_committment as (
SELECT
    'BH-CA-013' as CONTRACT_NUMBER,
    'Semi-Annual' as REBATE_FREQUENCY,
    'Commitment' as REBATE_PRIMARY_TYPE,
    '2020-11-23' as CONTRACT_START_DATE,
    '2027-02-24' as CONTRACT_END_DATE,
    '2024-02-25' as REBATE_START_DATE,
    '2027-02-24' as REBATE_END_DATE,
    CASE 
        WHEN CURRENT_DATE > CONTRACT_END_DATE THEN 'No'
        WHEN CURRENT_DATE < CONTRACT_START_DATE THEN 'No'
        ELSE 'Yes'
    END as CONTRACT_ACTIVE_STATUS,
    CASE 
        WHEN CURRENT_DATE > REBATE_END_DATE THEN 'No'
        WHEN CURRENT_DATE < REBATE_START_DATE THEN 'No'
        ELSE 'Yes'
    END as REBATE_ACTIVE_STATUS,
    MEASURE_PERIOD,
    REBATE_TIER,
    TOTAL_ORDERED,
    REBATE_AMOUNT
FROM
    BH_CA_013_rebate_tiers_committment
),
------------------------------------------------------------------------------------------------------------------------------
-- Contract: CCH-CA-016 (Abbott TAVI)
-- Rebate 1: Unit-Based Volumes 

CCH_CA_016_aggregated_data AS (
    SELECT
        CAST(DATE_TRUNC('QUARTER', AUTHORIZED_DATE_AND_TIME) as date) AS MEASURE_PERIOD,
        SUM(INVOICED_QUANTITY) AS TOTAL_ORDERED
    FROM
        BRONZE.PREMIER.PO_HISTORY_ITEMS 
    WHERE RECEIVING_STATUS_DESCRIPTION = 'Fully Received'
        AND INVOICE_MATCH_STATUS_DESCRIPTION = 'Matched'
        AND AUTHORIZED_DATE_AND_TIME >= '2024-07-01' 
        AND AUTHORIZED_DATE_AND_TIME <= '2026-06-30' 
        AND (PREMIER_MANUFACTURER_ITEM_NUMBER in (
        'NVRO-23',
        'NVRO-25',
        'NVRO-27',
        'NVRO-29',
        'NVRO-35',
        'NVTR-23',
        'NVTR-25',
        'NVTR-27',
        'NVTR-29')
        OR ERP_ITEM_NUMBER in (
        '800062887',
        '800062888',
        '800062889',
        '800062890',
        '800062891',
        '800062883',
        '800062884',
        '800062885',
        '800062886'))

    GROUP BY
        MEASURE_PERIOD
),
CCH_CA_016_rebate_tiers AS (
    SELECT
        MEASURE_PERIOD,
        TOTAL_ORDERED,
        CASE
            WHEN TOTAL_ORDERED >= 20 AND MEASURE_PERIOD >= '2025-04-01' THEN 'Tier 2'
            WHEN TOTAL_ORDERED >= 9 THEN 'Tier 1'
            ELSE 'No Tier'
        END AS REBATE_TIER,
        CASE
            WHEN TOTAL_ORDERED >= 20 AND MEASURE_PERIOD >= '2025-04-01' THEN 3250 * TOTAL_ORDERED -- Tier 2 rebate
            WHEN TOTAL_ORDERED >= 9 THEN 1250 * TOTAL_ORDERED -- Tier 1 rebate
            ELSE 0 -- No rebate for items below Tier 1
        END AS rebate_amount
    FROM
        CCH_CA_016_aggregated_data     
),

CCH_CA_016_expected_rebate as (
SELECT
    'CCH-CA-016' as CONTRACT_NUMBER,
    'Quarterly' as REBATE_FREQUENCY,
    'Unit-Based' as REBATE_PRIMARY_TYPE,
    '2024-07-01' as CONTRACT_START_DATE,
    '2026-06-30' as CONTRACT_END_DATE,
    '2024-07-01' as REBATE_START_DATE,
    '2026-06-30' as REBATE_END_DATE,
    CASE 
        WHEN CURRENT_DATE > CONTRACT_END_DATE THEN 'No'
        WHEN CURRENT_DATE < CONTRACT_START_DATE THEN 'No'
        ELSE 'Yes'
    END as CONTRACT_ACTIVE_STATUS,
    CASE 
        WHEN CURRENT_DATE > REBATE_END_DATE THEN 'No'
        WHEN CURRENT_DATE < REBATE_START_DATE THEN 'No'
        ELSE 'Yes'
    END as REBATE_ACTIVE_STATUS,
    MEASURE_PERIOD,
    REBATE_TIER,
    TOTAL_ORDERED,
    REBATE_AMOUNT
FROM
    CCH_CA_016_rebate_tiers
),

------------------------------------------------------------------
-- Contract: CCH-CA-013 (Redacted Customer)
-- Rebate 1: Unit-Based Volumes 


CCH_CA_013_aggregated_data AS (
    SELECT
        CAST(DATE_TRUNC('QUARTER', AUTHORIZED_DATE_AND_TIME) as date) AS MEASURE_PERIOD,
        SUM(ORDERED_QUANTITY) AS TOTAL_ORDERED
    FROM
        BRONZE.PREMIER.PO_HISTORY_ITEMS 
    WHERE RECEIVING_STATUS_DESCRIPTION = 'Fully Received'
        AND INVOICE_MATCH_STATUS_DESCRIPTION = 'Matched'
        AND AUTHORIZED_DATE_AND_TIME >= '2023-02-01' 
        AND AUTHORIZED_DATE_AND_TIME <= '2025-01-31' 
        AND (PREMIER_MANUFACTURER_ITEM_NUMBER in (
            '9-ACP2-007-016',
            '9-ACP2-007-018',
            '9-ACP2-007-020',
            '9-ACP2-007-022',
            '9-ACP2-010-025',
            '9-ACP2-010-028',
            '9-ACP2-010-031',
            '9-ACP2-010-034')
            OR ERP_ITEM_NUMBER in (
            '800010719',
            '800010720',
            '800010721',
            '800010722',
            '800010723',
            '800010724',
            '800010725',
            '800010726'))

    GROUP BY
        MEASURE_PERIOD
),
CCH_CA_013_rebate_tiers AS (
    SELECT
        MEASURE_PERIOD,
        TOTAL_ORDERED,
        CASE
            WHEN TOTAL_ORDERED >= 25 THEN 'Tier 4'
            WHEN TOTAL_ORDERED >= 20 THEN 'Tier 3'
            WHEN TOTAL_ORDERED >= 15 THEN 'Tier 2'
            WHEN TOTAL_ORDERED >= 10 THEN 'Tier 1'
            ELSE 'No Tier'
        END AS REBATE_TIER,
        CASE
            WHEN TOTAL_ORDERED >= 25 THEN 3500 * TOTAL_ORDERED -- Tier 4 rebate
            WHEN TOTAL_ORDERED >= 20 THEN 3000 * TOTAL_ORDERED -- Tier 3 rebate
            WHEN TOTAL_ORDERED >= 15 THEN 2500 * TOTAL_ORDERED -- Tier 2 rebate
            WHEN TOTAL_ORDERED >= 10 THEN 2000 * TOTAL_ORDERED -- Tier 1 rebate
            ELSE 0 -- No rebate for items below Tier 1
        END AS rebate_amount
    FROM
        CCH_CA_013_aggregated_data
),

CCH_CA_013_expected_rebate as (
SELECT
    'CCH-CA-013' as CONTRACT_NUMBER,
    'Quarterly' as REBATE_FREQUENCY,
    'Unit-Based' as REBATE_PRIMARY_TYPE,
    '2023-02-01' as CONTRACT_START_DATE,
    '2027-01-31' as CONTRACT_END_DATE,
    '2023-02-01' as REBATE_START_DATE,
    '2025-01-31' as REBATE_END_DATE,
    CASE 
        WHEN CURRENT_DATE > CONTRACT_END_DATE THEN 'No'
        WHEN CURRENT_DATE < CONTRACT_START_DATE THEN 'No'
        ELSE 'Yes'
    END as CONTRACT_ACTIVE_STATUS,
    CASE 
        WHEN CURRENT_DATE > REBATE_END_DATE THEN 'No'
        WHEN CURRENT_DATE < REBATE_START_DATE THEN 'No'
        ELSE 'Yes'
    END as REBATE_ACTIVE_STATUS,
    MEASURE_PERIOD,
    REBATE_TIER,
    TOTAL_ORDERED,
    REBATE_AMOUNT
FROM
    CCH_CA_013_rebate_tiers
),

----------------------------------------------------------------------------------
-- Contract:  BH-CA-037 (Electrophysiology - Pulsed Field Ablation)
-- Rebate: Per Units Sold

BH_CA_037_aggregated_data AS (
    
    SELECT
        CAST(DATE_TRUNC('QUARTER', AUTHORIZED_DATE_AND_TIME) as date) AS MEASURE_PERIOD,
        SUM(ORDERED_QUANTITY) AS TOTAL_ORDERED
    FROM
        BRONZE.PREMIER.PO_HISTORY_ITEMS 
    WHERE RECEIVING_STATUS_DESCRIPTION = 'Fully Received'
        AND INVOICE_MATCH_STATUS_DESCRIPTION = 'Matched'
        AND AUTHORIZED_DATE_AND_TIME >= '2024-08-01'
        AND AUTHORIZED_DATE_AND_TIME <= '2026-05-01'
        AND (PREMIER_MANUFACTURER_ITEM_NUMBER in (
            'M004PF41M401',
            'M004PF41M402')
            OR ERP_ITEM_NUMBER in (
            '800062478',
            '800062479'))

    GROUP BY
        MEASURE_PERIOD
),
BH_CA_037_rebate_tiers AS (
    SELECT
        MEASURE_PERIOD,
        TOTAL_ORDERED,
        CASE
            WHEN TOTAL_ORDERED >= 60 THEN 'Tier 4'
            WHEN TOTAL_ORDERED >= 48 THEN 'Tier 3'
            WHEN TOTAL_ORDERED >= 36 THEN 'Tier 2'
            WHEN TOTAL_ORDERED >= 24 THEN 'Tier 1'
            ELSE 'No Tier'
        END AS REBATE_TIER,
        CASE
            WHEN TOTAL_ORDERED >= 60 THEN 2000 * TOTAL_ORDERED -- Tier 4 rebate
            WHEN TOTAL_ORDERED >= 48 THEN 1750 * TOTAL_ORDERED -- Tier 3 rebate
            WHEN TOTAL_ORDERED >= 36 THEN 1500 * TOTAL_ORDERED -- Tier 2 rebate
            WHEN TOTAL_ORDERED >= 24 THEN 1000 * TOTAL_ORDERED -- Tier 1 rebate
            ELSE 0 -- No rebate for items below Tier 1
        END AS rebate_amount
    FROM
        BH_CA_037_aggregated_data
),

BH_CA_037_expected_rebate as (
SELECT
    'BH-CA-037' as CONTRACT_NUMBER,
    'Quarterly' as REBATE_FREQUENCY,
    'Unit-Based' as REBATE_PRIMARY_TYPE,
    '2024-04-01' as CONTRACT_START_DATE,
    '2026-05-01' as CONTRACT_END_DATE,
    '2024-08-01' as REBATE_START_DATE,
    '2026-05-01' as REBATE_END_DATE,
    CASE 
        WHEN CURRENT_DATE > CONTRACT_END_DATE THEN 'No'
        WHEN CURRENT_DATE < CONTRACT_START_DATE THEN 'No'
        ELSE 'Yes'
    END as CONTRACT_ACTIVE_STATUS,
    CASE 
        WHEN CURRENT_DATE > REBATE_END_DATE THEN 'No'
        WHEN CURRENT_DATE < REBATE_START_DATE THEN 'No'
        ELSE 'Yes'
    END as REBATE_ACTIVE_STATUS,
    MEASURE_PERIOD,
    REBATE_TIER,
    TOTAL_ORDERED,
    REBATE_AMOUNT
FROM
    BH_CA_037_rebate_tiers
),

-----------------------------------------------------------------------------------
-- Contract: CCH-CA-012 (Medtonic CBT TAVR Agreement)
-- Rebate 1: Unit-Based Volumes 

CCH_CA_012_aggregated_data AS (
  SELECT
        CAST(DATE_TRUNC('QUARTER', AUTHORIZED_DATE_AND_TIME) as date) AS MEASURE_PERIOD,
        CASE 
            WHEN PREMIER_MANUFACTURER_ITEM_NUMBER in ('EVPROPLUS-23US','EVPROPLUS-26US ','EVPROPLUS-29US ','EVPROPLUS-34US ','EVFXPLUS-23','EVFXPLUS-26','EVFXPLUS-29', 'EVFXPLUS-34') THEN 'Evolut FX+'
            ELSE 'Evolut FX'
        END AS PRODUCT_LINE,
        SUM(ORDERED_QUANTITY) AS TOTAL_ORDERED
    FROM
        BRONZE.PREMIER.PO_HISTORY_ITEMS 
    WHERE RECEIVING_STATUS_DESCRIPTION = 'Fully Received'
        AND INVOICE_MATCH_STATUS_DESCRIPTION = 'Matched'
        AND AUTHORIZED_DATE_AND_TIME >= '2020-11-10' 
        AND AUTHORIZED_DATE_AND_TIME <= '2025-04-28' 
        --Contract term: 11/10/2020 - 4/28/2025
       AND (PREMIER_MANUFACTURER_ITEM_NUMBER in (
            'EVOLUTFX-23','EVOLUTFX-26','EVOLUTFX-29','EVOLUTFX-34','EVPROPLUS-23US',
            'EVPROPLUS-26US','EVPROPLUS-29US','EVPROPLUS-34US','EvolutR-34-US','EvolutR-23-US',
            'EvolutR-26-US','EvolutR-29-US','EVFXPLUS-23','EVFXPLUS-26','EVFXPLUS-29',
            'EVFXPLUS-34','EVOLUTFX-23','EVOLUTFX-26','EVOLUTFX-29 ','EVOLUTFX-34')
       
            OR ERP_ITEM_NUMBER  in (
            '800012491', '800012493','800012492','800012494',
            '800001181','800001182','800001183','800001184',
            '840285474','840204598','840204599','840204600',
            '800065135','800065136','800065137','800065138',
            '800012491','800012493','800012492', '800012494'))
    
        GROUP BY ALL
),

CCH_CA_012_total_orders AS (
    SELECT 
        MEASURE_PERIOD,
        SUM(TOTAL_ORDERED) AS TOTAL_ORDERED
    FROM 
        CCH_CA_012_aggregated_data
    GROUP BY MEASURE_PERIOD
),

CCH_CA_012_rebate_tiers AS (
    SELECT 
        t.MEASURE_PERIOD,
        t.TOTAL_ORDERED,
        CASE 
            WHEN t.TOTAL_ORDERED >= 36 THEN 'Tier 2'
            WHEN t.TOTAL_ORDERED >= 24 THEN 'Tier 1'
            ELSE 'No Tier'
        END AS REBATE_TIER
    FROM 
        CCH_CA_012_total_orders t
),

CCH_CA_012_rebate_calculation AS (
    SELECT 
        a.MEASURE_PERIOD,
        a.PRODUCT_LINE,
        a.TOTAL_ORDERED,
        r.REBATE_TIER,
        CASE 
            WHEN r.REBATE_TIER = 'Tier 2' AND a.PRODUCT_LINE = 'Evolut FX' THEN 3000 * a.TOTAL_ORDERED
            WHEN r.REBATE_TIER = 'Tier 2' AND a.PRODUCT_LINE = 'Evolut FX+' THEN 2000 * a.TOTAL_ORDERED
            WHEN r.REBATE_TIER = 'Tier 1' AND a.PRODUCT_LINE = 'Evolut FX' THEN 2000 * a.TOTAL_ORDERED
            WHEN r.REBATE_TIER = 'Tier 1' AND a.PRODUCT_LINE = 'Evolut FX+' THEN 1000 * a.TOTAL_ORDERED
            ELSE 0
        END AS REBATE_AMOUNT
    FROM 
        CCH_CA_012_aggregated_data a
    JOIN 
        CCH_CA_012_rebate_tiers r 
        ON a.MEASURE_PERIOD = r.MEASURE_PERIOD
),

CCH_CA_012_expected_rebate AS (
    SELECT
        'CCH-CA-012' AS CONTRACT_NUMBER,
        'Quarterly' AS REBATE_FREQUENCY,
        'Unit-Based' AS REBATE_PRIMARY_TYPE,
        '2024-11-01' AS CONTRACT_START_DATE,
        '2027-11-01' AS CONTRACT_END_DATE,
        '2020-11-10' AS REBATE_START_DATE,
        '2025-04-28' AS REBATE_END_DATE,
        CASE 
            WHEN CURRENT_DATE > CONTRACT_END_DATE THEN 'No'
            WHEN CURRENT_DATE < CONTRACT_START_DATE THEN 'No'
            ELSE 'Yes'
        END AS CONTRACT_ACTIVE_STATUS,
        CASE 
            WHEN CURRENT_DATE > REBATE_END_DATE THEN 'No'
            WHEN CURRENT_DATE < REBATE_START_DATE THEN 'No'
            ELSE 'Yes'
        END AS REBATE_ACTIVE_STATUS,
        r.MEASURE_PERIOD,
        r.REBATE_TIER,
        SUM(r.TOTAL_ORDERED) AS TOTAL_ORDERED,
        SUM(r.REBATE_AMOUNT) AS REBATE_AMOUNT
    FROM 
        CCH_CA_012_rebate_calculation r
    GROUP BY 
        r.MEASURE_PERIOD, r.REBATE_TIER
),


--------------------------------------------------------------------------------------------------------------------------------------------------
-- Contract: BH-OR-045 (Redacted Customer)
-- Rebate 1: Unit-Based Volumes 


BH_OR_045_yearly_ncp AS (
    SELECT
        --TO_DATE(YEAR(AUTHORIZED_DATE_AND_TIME) || '-01-01') as MEASURE_PERIOD,
        DATE_TRUNC('YEAR', DATEADD(YEAR, DATEDIFF(YEAR, '2023-12-05', AUTHORIZED_DATE_AND_TIME), '2023-12-05')) AS MEASURE_PERIOD,
        SUM(INVOICED_QUANTITY) AS TOTAL_ORDERED,
        SUM(INVOICED_AMOUNT) AS TOTAL_NCP--,
        --LAG(TOTAL_NCP) OVER (ORDER BY MEASURE_PERIOD) AS PREVIOUS_YEAR_NCP
    FROM BRONZE.PREMIER.PO_HISTORY_ITEMS
    WHERE (PREMIER_MANUFACTURER_ITEM_NUMBER in ('MBR-000211')
    OR ERP_ITEM_NUMBER IN ('800029520'))
    AND RECEIVING_STATUS_DESCRIPTION = 'Fully Received'
    AND INVOICE_MATCH_STATUS_DESCRIPTION = 'Matched'
    AND AUTHORIZED_DATE_AND_TIME >= '2023-12-05'
    AND AUTHORIZED_DATE_AND_TIME <= '2025-12-31'
    GROUP BY MEASURE_PERIOD
),
BH_OR_045_rebate_calculation AS (
    SELECT
        MEASURE_PERIOD,
        TOTAL_ORDERED,
        TOTAL_NCP,
        --PREVIOUS_YEAR_NCP,
        -- Calculate INCP
        --COALESCE(total_ncp - previous_year_ncp, 0) AS INCP,
        -- Calculate rebate only if units sold >= 62
        CASE
            WHEN TOTAL_ORDERED >= 62 THEN (TOTAL_NCP * 0.1)
            --WHEN TOTAL_ORDERED >= 62 AND COALESCE(total_ncp - previous_year_ncp, 0) > 0
            --THEN COALESCE(total_ncp - previous_year_ncp, 0) * 0.1
            ELSE 0
        END AS REBATE_AMOUNT
    FROM BH_OR_045_yearly_ncp
),

BH_OR_045_expected_rebate as (

SELECT
    'BH-OR-045' as CONTRACT_NUMBER,
    'Annual' as REBATE_FREQUENCY,
    'Unit-Based' as REBATE_PRIMARY_TYPE,
    '2023-12-05' as CONTRACT_START_DATE,
    '2025-12-31' as CONTRACT_END_DATE,
    '2023-12-05' as REBATE_START_DATE,
    '2025-12-31' as REBATE_END_DATE,
   CASE 
        WHEN CURRENT_DATE > CONTRACT_END_DATE THEN 'No'
        WHEN CURRENT_DATE < CONTRACT_START_DATE THEN 'No'
        ELSE 'Yes'
    END as CONTRACT_ACTIVE_STATUS,
    CASE 
        WHEN CURRENT_DATE > REBATE_END_DATE THEN 'No'
        WHEN CURRENT_DATE < REBATE_START_DATE THEN 'No'
        ELSE 'Yes'
    END as REBATE_ACTIVE_STATUS,
    MEASURE_PERIOD,
    NULL as REBATE_TIER,
    TOTAL_ORDERED,
    REBATE_AMOUNT
    --total_units,
    --total_ncp,
    --previous_year_ncp,
    --incp
FROM BH_OR_045_rebate_calculation

),

-------------------------------------------------------------------------------------------------------------------------------------------------

--------------------------------------------------------------------------------------------------------------------------------------------------
-- Contract: BH-CA-034 (Redacted Customer)
-- Rebate 1: Per Units Sold

BH_CA_034_aggregated_data AS (
    SELECT
        DATE_TRUNC('QUARTER', AUTHORIZED_DATE_AND_TIME) AS MEASURE_PERIOD,
        SUM(ORDERED_QUANTITY) AS TOTAL_ORDERED
    FROM
        BRONZE.PREMIER.PO_HISTORY_ITEMS
    WHERE RECEIVING_STATUS_DESCRIPTION = 'Fully Received'
        AND INVOICE_MATCH_STATUS_DESCRIPTION = 'Matched'
        AND AUTHORIZED_DATE_AND_TIME >= '2024-08-07' 
        AND AUTHORIZED_DATE_AND_TIME <= '2025-08-06' 
        AND (PREMIER_MANUFACTURER_ITEM_NUMBER = 'PAS2MA'
            OR ERP_ITEM_NUMBER = '800024660')
    GROUP BY
        MEASURE_PERIOD
),
BH_CA_034_rebate_tiers AS (
    SELECT
        MEASURE_PERIOD,
        TOTAL_ORDERED,
        CASE
            WHEN TOTAL_ORDERED >= 8 THEN 'Tier 4'
            WHEN TOTAL_ORDERED >= 5 THEN 'Tier 3'
            WHEN TOTAL_ORDERED >= 3 THEN 'Tier 2'
            WHEN TOTAL_ORDERED >= 0 THEN 'Tier 1'
            ELSE 'No Tier'
        END AS REBATE_TIER,
        CASE
            WHEN TOTAL_ORDERED >= 8 THEN 2400 * TOTAL_ORDERED -- Tier 4 rebate
            WHEN TOTAL_ORDERED >= 5 THEN 1900 * TOTAL_ORDERED -- Tier 3 rebate
            WHEN TOTAL_ORDERED >= 3 THEN 1400 * TOTAL_ORDERED -- Tier 2 rebate
            WHEN TOTAL_ORDERED >= 0 THEN 700 * TOTAL_ORDERED -- Tier 1 rebate
            ELSE 0 -- No rebate for items below Tier 1
        END AS rebate_amount
    FROM
        BH_CA_034_aggregated_data
),

BH_CA_034_expected_rebate as (
SELECT
    'BH-CA-034' as CONTRACT_NUMBER,
    'Quarterly' as REBATE_FREQUENCY,
    'Unit-Based' as REBATE_PRIMARY_TYPE,
    '2024-10-23' as CONTRACT_START_DATE,
    '2026-12-31' as CONTRACT_END_DATE,
    '2024-08-07' as REBATE_START_DATE,
    '2025-08-06' as REBATE_END_DATE,
    CASE 
        WHEN CURRENT_DATE > CONTRACT_END_DATE THEN 'No'
        WHEN CURRENT_DATE < CONTRACT_START_DATE THEN 'No'
        ELSE 'Yes'
    END as CONTRACT_ACTIVE_STATUS,
    CASE 
        WHEN CURRENT_DATE > REBATE_END_DATE THEN 'No'
        WHEN CURRENT_DATE < REBATE_START_DATE THEN 'No'
        ELSE 'Yes'
    END as REBATE_ACTIVE_STATUS,
    MEASURE_PERIOD,
    REBATE_TIER,
    TOTAL_ORDERED,
    REBATE_AMOUNT
FROM
    BH_CA_034_rebate_tiers
),
------------------------------------------------------------------------------------------------------------------------------------
-- Contract: BH-CA-034 (Redacted Customer)
-- Rebate 2: Annual True-Up

BH_CA_034_aggregated_data_annual AS (
    SELECT
        '2024-08-07' AS MEASURE_PERIOD,
        SUM(ORDERED_QUANTITY) AS TOTAL_ORDERED
    FROM
        BRONZE.PREMIER.PO_HISTORY_ITEMS
    WHERE RECEIVING_STATUS_DESCRIPTION = 'Fully Received'
        AND INVOICE_MATCH_STATUS_DESCRIPTION = 'Matched'
        AND AUTHORIZED_DATE_AND_TIME >= '2024-08-07' 
        AND AUTHORIZED_DATE_AND_TIME <= '2025-08-06' 
        AND PREMIER_MANUFACTURER_ITEM_NUMBER = 'PAS2MA'
    GROUP BY
        MEASURE_PERIOD
),
BH_CA_034_rebate_tiers_annual AS (
    SELECT
        MEASURE_PERIOD,
        TOTAL_ORDERED,
        CASE
            WHEN TOTAL_ORDERED >= 8 THEN 'Tier 4'
            WHEN TOTAL_ORDERED >= 5 THEN 'Tier 3'
            WHEN TOTAL_ORDERED >= 3 THEN 'Tier 2'
            WHEN TOTAL_ORDERED >= 0 THEN 'Tier 1'
            ELSE 'No Tier'
        END AS REBATE_TIER,
        CASE
            WHEN TOTAL_ORDERED >= 8 THEN 2400 * TOTAL_ORDERED -- Tier 4 rebate
            WHEN TOTAL_ORDERED >= 5 THEN 1900 * TOTAL_ORDERED -- Tier 3 rebate
            WHEN TOTAL_ORDERED >= 3 THEN 1400 * TOTAL_ORDERED -- Tier 2 rebate
            WHEN TOTAL_ORDERED >= 0 THEN 700 * TOTAL_ORDERED -- Tier 1 rebate
            ELSE 0 -- No rebate for items below Tier 1
        END AS rebate_amount
    FROM
        BH_CA_034_aggregated_data_annual
),

BH_CA_034_expected_rebate_annual as (
SELECT
    'BH-CA-034' as CONTRACT_NUMBER,
    'Annual' as REBATE_FREQUENCY,
    'Unit-Based' as REBATE_PRIMARY_TYPE,
    '2024-10-23' as CONTRACT_START_DATE,
    '2026-12-31' as CONTRACT_END_DATE,
    '2024-08-07' as REBATE_START_DATE,
    '2025-08-06' as REBATE_END_DATE,
    CASE 
        WHEN CURRENT_DATE > CONTRACT_END_DATE THEN 'No'
        WHEN CURRENT_DATE < CONTRACT_START_DATE THEN 'No'
        ELSE 'Yes'
    END as CONTRACT_ACTIVE_STATUS,
    CASE 
        WHEN CURRENT_DATE > REBATE_END_DATE THEN 'No'
        WHEN CURRENT_DATE < REBATE_START_DATE THEN 'No'
        ELSE 'Yes'
    END as REBATE_ACTIVE_STATUS,
    MEASURE_PERIOD,
    REBATE_TIER,
    TOTAL_ORDERED,
    REBATE_AMOUNT
FROM
    BH_CA_034_rebate_tiers_annual
),


------------------------------------------------------------------------------------------------------------------------------------
-- Contract: MS7940EX (Redacted Customer)
-- Rebate 1: Volume-based quarterly rebate 

MS7940EX_aggregated_data AS (
    -- Aggregate data by quarter
    SELECT
        DATE_TRUNC('QUARTER', AUTHORIZED_DATE_AND_TIME) AS MEASURE_PERIOD,
        SUM(ORDERED_QUANTITY) AS TOTAL_ORDERED
    FROM BRONZE.PREMIER.PO_HISTORY_ITEMS
    WHERE RECEIVING_STATUS_DESCRIPTION = 'Fully Received'
        AND INVOICE_MATCH_STATUS_DESCRIPTION = 'Matched'
        AND AUTHORIZED_DATE_AND_TIME >= '2024-12-01'
        AND AUTHORIZED_DATE_AND_TIME <= '2026-11-30'
        AND (PREMIER_MANUFACTURER_ITEM_NUMBER IN (
            'E200-25M', 
            'E200-27M', 
            'E200-29M', 
            'E200-31M', 
            'E200-33M')
        OR ERP_ITEM_NUMBER in (
            '800018796',
            '800018797',
            '800018798',
            '800018799',
            '800018800'))
    GROUP BY MEASURE_PERIOD
),
MS7940EX_rebate_tiers AS (
    SELECT
        MEASURE_PERIOD,
        TOTAL_ORDERED,
        CASE 
            WHEN TOTAL_ORDERED >= 35 THEN 'Volume Rebate Eligible'
            ELSE 'No Rebate'
        END AS REBATE_TIER,
        CASE
            WHEN TOTAL_ORDERED >= 35 THEN 2000 * TOTAL_ORDERED  -- THIS NEEDS REVISION, SEE TRACKER
            ELSE 0
        END AS REBATE_AMOUNT
    FROM MS7940EX_aggregated_data
),
MS7940EX_expected_rebate AS (
    SELECT
        'MS7940EX' AS CONTRACT_NUMBER,
        'Quarterly' AS REBATE_FREQUENCY,
        'Unit-Based' AS REBATE_PRIMARY_TYPE,
        '2024-12-01' AS CONTRACT_START_DATE,
        '2026-11-30' AS CONTRACT_END_DATE,
        '2024-12-01' AS REBATE_START_DATE,
        '2026-11-30' AS REBATE_END_DATE,
        CASE 
            WHEN CURRENT_DATE > '2026-11-30' THEN 'No'
            WHEN CURRENT_DATE < '2024-12-01' THEN 'No'
            ELSE 'Yes'
        END AS CONTRACT_ACTIVE_STATUS,
        CASE 
            WHEN CURRENT_DATE > '2026-11-30' THEN 'No'
            WHEN CURRENT_DATE < '2024-12-01' THEN 'No'
            ELSE 'Yes'
        END AS REBATE_ACTIVE_STATUS,
        MEASURE_PERIOD,
        REBATE_TIER,
        TOTAL_ORDERED,
        REBATE_AMOUNT
    FROM MS7940EX_rebate_tiers
),

------------------------------------------------------------------------------------------------------------------------------------
-- Contract: BH-CA-009 (Redacted Customer)
-- Rebate 1: Volume-based quarterly rebate 

bhca009_quarterly_data AS (
    SELECT
        DATE_TRUNC('QUARTER', AUTHORIZED_DATE_AND_TIME) AS MEASURE_PERIOD,
        SUM(INVOICED_QUANTITY) AS TOTAL_ORDERED
    FROM BRONZE.PREMIER.PO_HISTORY_ITEMS
    WHERE RECEIVING_STATUS_DESCRIPTION = 'Fully Received'
        AND INVOICE_MATCH_STATUS_DESCRIPTION = 'Matched'
        AND AUTHORIZED_DATE_AND_TIME BETWEEN '2025-01-01' AND '2025-12-31'
        AND (PREMIER_MANUFACTURER_ITEM_NUMBER IN (
            'S3URCM20A',
            'S3URCM23A',
            'S3URCM26A',
            'S3URCM29A',
            '9600CM20A',
            '9600CM23A',
            '9600CM26A',
            '9600CM29A',
            'S3UCM220A',
            'S3UCM223A',
            'S3UCM226A',
            '9600CT20A',
            '9600CT23A',
            '9600CT26A',
            '9600CT29A',
            'S3USTA120A',
            'S3USTA123A',
            'S3USTA126A') 
            OR
            ERP_ITEM_NUMBER IN (
            '800029115',
            '800029116',
            '800029117',
            '800029118',
            '840226938',
            '840226939',
            '840226940',
            '800007099',
            '800007100',
            '800007101',
            '800006386',
            '800006387',
            '800006388'))
    
    GROUP BY ALL
),
bhca009_quarterly_rebate AS (
    SELECT
        MEASURE_PERIOD,
        TOTAL_ORDERED,
        CASE
            WHEN TOTAL_ORDERED BETWEEN 8 AND 19 THEN 750
            WHEN TOTAL_ORDERED BETWEEN 20 AND 29 THEN 1000
            WHEN TOTAL_ORDERED BETWEEN 30 AND 39 THEN 1500
            WHEN TOTAL_ORDERED BETWEEN 40 AND 49 THEN 2000
            WHEN TOTAL_ORDERED BETWEEN 50 AND 64 THEN 2500
            WHEN TOTAL_ORDERED BETWEEN 65 AND 74 THEN 3000
            WHEN TOTAL_ORDERED BETWEEN 75 AND 84 THEN 3500
            WHEN TOTAL_ORDERED >= 85 THEN 4000
            ELSE 0
        END * TOTAL_ORDERED AS REBATE_AMOUNT,
        CASE
            WHEN TOTAL_ORDERED >= 8 THEN 'Volume Eligible'
            ELSE 'No Rebate'
        END AS REBATE_TIER
    FROM bhca009_quarterly_data
),

-- Rebate 2: Annual Volume Supplemental Rebate --
bhca009_annual_data AS (
    SELECT
        '2025-01-01' AS MEASURE_PERIOD,
         SUM(INVOICED_QUANTITY) AS TOTAL_ORDERED
    FROM BRONZE.PREMIER.PO_HISTORY_ITEMS
    WHERE RECEIVING_STATUS_DESCRIPTION = 'Fully Received'
        AND INVOICE_MATCH_STATUS_DESCRIPTION = 'Matched'
        AND AUTHORIZED_DATE_AND_TIME BETWEEN '2025-01-01' AND '2025-12-31'
        AND (PREMIER_MANUFACTURER_ITEM_NUMBER IN (
            'S3URCM20A',
            'S3URCM23A',
            'S3URCM26A',
            'S3URCM29A',
            '9600CM20A',
            '9600CM23A',
            '9600CM26A',
            '9600CM29A',
            'S3UCM220A',
            'S3UCM223A',
            'S3UCM226A',
            '9600CT20A',
            '9600CT23A',
            '9600CT26A',
            '9600CT29A',
            'S3USTA120A',
            'S3USTA123A',
            'S3USTA126A') 
            OR
            ERP_ITEM_NUMBER IN (
            '800029115',
            '800029116',
            '800029117',
            '800029118',
            '840226938',
            '840226939',
            '840226940',
            '800007099',
            '800007100',
            '800007101',
            '800006386',
            '800006387',
            '800006388'))
    
),
bhca009_annual_rebate AS (
    SELECT
        MEASURE_PERIOD,
        TOTAL_ORDERED,
        CASE
            WHEN TOTAL_ORDERED BETWEEN 32 AND 79 THEN 750
            WHEN TOTAL_ORDERED BETWEEN 80 AND 119 THEN 1000
            WHEN TOTAL_ORDERED BETWEEN 120 AND 159 THEN 1500
            WHEN TOTAL_ORDERED BETWEEN 160 AND 199 THEN 2000
            WHEN TOTAL_ORDERED BETWEEN 200 AND 259 THEN 2500
            WHEN TOTAL_ORDERED BETWEEN 260 AND 299 THEN 3000
            WHEN TOTAL_ORDERED BETWEEN 300 AND 339 THEN 3500
            WHEN TOTAL_ORDERED >= 340 THEN 4000
            ELSE 0
        END * TOTAL_ORDERED AS REBATE_AMOUNT,
        CASE
            WHEN TOTAL_ORDERED >= 32 THEN 'Annual Volume Eligible'
            ELSE 'No Rebate'
        END AS REBATE_TIER
    FROM bhca009_annual_data
),

-- Rebate 3: Market Share Commitment Rebate --
bhca009_marketshare_data AS (
    SELECT
        '2025-01-01' AS MEASURE_PERIOD,
        SUM(CASE WHEN PREMIER_MANUFACTURER_ITEM_NUMBER IN (
            'S3URCM20A',
            'S3URCM23A',
            'S3URCM26A',
            'S3URCM29A',
            '9600CM20A',
            '9600CM23A',
            '9600CM26A',
            '9600CM29A',
            'S3UCM220A',
            'S3UCM223A',
            'S3UCM226A',
            '9600CT20A',
            '9600CT23A',
            '9600CT26A',
            '9600CT29A',
            'S3USTA120A',
            'S3USTA123A',
            'S3USTA126A') 
            OR
            ERP_ITEM_NUMBER IN (
            '800029115',
            '800029116',
            '800029117',
            '800029118',
            '840226938',
            '840226939',
            '840226940',
            '800007099',
            '800007100',
            '800007101',
            '800006386',
            '800006387',
            '800006388'
            )         
            THEN INVOICED_QUANTITY ELSE 0 END) AS edwards_units,
        SUM(CASE WHEN PREMIER_MANUFACTURER_ITEM_NUMBER IN (
            'EVOLUTFX-23','EVOLUTFX-26','EVOLUTFX-29','EVOLUTFX-34','EVPROPLUS-23US', 'EVPROPLUS-26US','EVPROPLUS-29US',
            'EVPROPLUS-34US','EvolutR-34-US','EvolutR-23-US','EvolutR-26-US','EvolutR-29-US','EVFXPLUS-23','EVFXPLUS-26',
            'EVFXPLUS-29','EVFXPLUS-34')
            OR
            ERP_ITEM_NUMBER IN (
            '800012491','800012492','800012493','800012494',
            '840283586','840204598','840204599','840204600') 
            THEN INVOICED_QUANTITY ELSE 0 END) AS medtronic_units,
        SUM(CASE WHEN PREMIER_MANUFACTURER_ITEM_NUMBER IN (
            'NVTR-23','NVTR-25','NVTR-27','NVTR-29','NVRO-23','NVRO-25','NVRO-27','NVRO-29','NVRO-35') 
            OR ERP_ITEM_NUMBER IN (
            '800062883','800062884','800062885','800062886',
            '800062887','800062888','800062889','800062890','800062891') THEN INVOICED_QUANTITY ELSE 0 END) AS abbott_units
    FROM BRONZE.PREMIER.PO_HISTORY_ITEMS
    WHERE RECEIVING_STATUS_DESCRIPTION = 'Fully Received'
        AND INVOICE_MATCH_STATUS_DESCRIPTION = 'Matched'
        AND AUTHORIZED_DATE_AND_TIME BETWEEN '2025-01-01' AND '2025-12-31'
),
bhca009_marketshare_calc AS (
    SELECT
        MEASURE_PERIOD,
        edwards_units,
        (edwards_units + medtronic_units + abbott_units) AS total_units,
        CASE
            WHEN (edwards_units + medtronic_units + abbott_units) = 0 THEN 0
            ELSE edwards_units * 1.0 / (edwards_units + medtronic_units + abbott_units)
        END AS market_share,
        CASE
            WHEN edwards_units >= 176 AND edwards_units * 1.0 / (edwards_units + medtronic_units + abbott_units) >= 1.2 THEN 289200
            WHEN edwards_units >= 176 AND edwards_units * 1.0 / (edwards_units + medtronic_units + abbott_units) >= 1.1 THEN 265100
            WHEN edwards_units >= 176 AND edwards_units * 1.0 / (edwards_units + medtronic_units + abbott_units) >= 1.0 THEN 241000
            WHEN edwards_units >= 176 AND edwards_units * 1.0 / (edwards_units + medtronic_units + abbott_units) >= 0.9 THEN 216900
            ELSE 0
        END AS REBATE_AMOUNT,
        CASE
            WHEN edwards_units >= 176 AND edwards_units * 1.0 / (edwards_units + medtronic_units + abbott_units) >= 0.9 THEN 'Market Share Eligible'
            ELSE 'No Rebate'
        END AS REBATE_TIER,
        edwards_units AS TOTAL_ORDERED
    FROM bhca009_marketshare_data
),

-- Final Union of All Rebate Types
BH_CA_009_expected_rebate AS (
    SELECT 'BH-CA-009' AS CONTRACT_NUMBER, 'Quarterly' AS REBATE_FREQUENCY, 'Unit-Based Tiered' AS REBATE_PRIMARY_TYPE,
           '2024-12-20' AS CONTRACT_START_DATE, '2026-06-30' AS CONTRACT_END_DATE,
           '2025-01-01' AS REBATE_START_DATE, '2025-12-31' AS REBATE_END_DATE,
           CASE WHEN CURRENT_DATE BETWEEN '2024-12-20' AND '2026-06-30' THEN 'Yes' ELSE 'No' END AS CONTRACT_ACTIVE_STATUS,
           CASE WHEN CURRENT_DATE BETWEEN '2025-01-01' AND '2025-12-31' THEN 'Yes' ELSE 'No' END AS REBATE_ACTIVE_STATUS,
           MEASURE_PERIOD, REBATE_TIER, TOTAL_ORDERED, REBATE_AMOUNT
    FROM bhca009_quarterly_rebate
    UNION
    SELECT 'BH-CA-009', 'Annual', 'Unit-Based Tiered', '2024-12-20', '2026-06-30',
           '2025-01-01', '2025-12-31',
           CASE WHEN CURRENT_DATE BETWEEN '2024-12-20' AND '2026-06-30' THEN 'Yes' ELSE 'No' END,
           CASE WHEN CURRENT_DATE BETWEEN '2025-01-01' AND '2025-12-31' THEN 'Yes' ELSE 'No' END,
           MEASURE_PERIOD, REBATE_TIER, TOTAL_ORDERED, REBATE_AMOUNT
    FROM bhca009_annual_rebate
    UNION
    SELECT 'BH-CA-009', 'Annual', 'Market Share Commitment', '2024-12-20', '2026-06-30',
           '2025-01-01', '2025-12-31',
           CASE WHEN CURRENT_DATE BETWEEN '2024-12-20' AND '2026-06-30' THEN 'Yes' ELSE 'No' END,
           CASE WHEN CURRENT_DATE BETWEEN '2025-01-01' AND '2025-12-31' THEN 'Yes' ELSE 'No' END,
           MEASURE_PERIOD, REBATE_TIER, TOTAL_ORDERED, REBATE_AMOUNT
    FROM bhca009_marketshare_calc
),

bhca001_marketshare_raw AS (
    SELECT
        DATE_TRUNC('QUARTER', AUTHORIZED_DATE_AND_TIME) AS MEASURE_PERIOD,
                SUM(CASE WHEN (
                 PREMIER_MANUFACTURER_ITEM_NUMBER IN (
                'H7493941808220','H7493941808250','H7493941808270','H7493941808300','H7493941808350','H7493941808400','H7493941808450',
                'H7493941808500','H7493941812220','H7493941812250','H7493941812270','H7493941812300','H7493941812350','H7493941812400',
                'H7493941812450','H7493941812500','H7493941816220','H7493941816250','H7493941816270','H7493941816300','H7493941816350',
                'H7493941816400','H7493941816450','H7493941816500','H7493941820220','H7493941820250','H7493941820270','H7493941820300',
                'H7493941820350','H7493941820400','H7493941820450','H7493941820500','H7493941824220','H7493941824250','H7493941824270',
                'H7493941824300','H7493941824350','H7493941824400','H7493941824450','H7493941824500','H7493941828220','H7493941828250',
                'H7493941828270','H7493941828300','H7493941828350','H7493941828400','H7493941828450','H7493941828500','H7493941832220',
                'H7493941832250','H7493941832270','H7493941832300','H7493941832350','H7493941832400','H7493941832450','H7493941832500',
                'H7493941838220','H7493941838250','H7493941838270','H7493941838300','H7493941838350','H7493941838400','H7493941848250',
                'H7493941848270','H7493941848300','H7493941848350','H7493941848400'
                ) OR ERP_ITEM_NUMBER IN (
                    '800007647','800007648','800007649','800007650','800007651','800007652','800007653',
                    '800007654','800007655','800007656','800007657','800007658','800007659','800007660','800007661',
                    '800007662','800007663','800007664','800007665','800007666','800007667','800007668','800007669',
                    '800007670','800007671','800007672','800007673','800007674','800007675','800007676','800007677',
                    '800007678','800007679','800007680','800007681','800007682','800007683','800007684','800007685',
                    '800007686','800007687','800007688','800007689','800007690','800007691','800007692','800007693',
                    '800007694','800007695','800007696','800007697','800007698','800007699','800007700','800007701',
                    '800007702','800007703','800007704','800007705','800007706','800007707','800007708','800007709',
                    '800007710','800007711')
            ) THEN INVOICED_QUANTITY ELSE 0 END) AS synergy_xd_units,
        SUM(CASE WHEN (
                PREMIER_MANUFACTURER_ITEM_NUMBER IN (
                    'H7493942808350','H7493942808400','H7493942808450','H7493942808500','H7493942812350','H7493942812400','H7493942812450',
                    'H7493942812500','H7493942816350','H7493942816400','H7493942816450','H7493942816500','H7493942820350','H7493942820400',
                    'H7493942820450','H7493942820500','H7493942824350','H7493942824400','H7493942824450','H7493942824500','H7493942828350',
                    'H7493942828400','H7493942828450','H7493942828500','H7493942832350','H7493942832400','H7493942832450','H7493942832500') 
                OR ERP_ITEM_NUMBER IN (
                    '800007712','800007713','800007714','800007715','800007716','800007717','800007718','800007719',
                    '800007720','800007721','800007722','800007723','800007724','800007725','800007726','800007727',
                    '800007728','800007729','800007730','800007731','800007732','800007733','800007734','800007735',
                    '800007736','800007737','800007738','800007739')
            ) THEN INVOICED_QUANTITY ELSE 0 END) AS megatron_units,           
        SUM(CASE WHEN (
                PREMIER_MANUFACTURER_ITEM_NUMBER IN (
                    'H74939032503080','H74939032504080','H74939032506080') 
                    OR ERP_ITEM_NUMBER IN (
                    '800033331','800033332','800033333')
            ) THEN INVOICED_QUANTITY ELSE 0 END) AS balloon_units,
        synergy_xd_units + megatron_units + balloon_units AS boston_units,
        
        SUM(CASE WHEN (
            (ERP_ITEM_NUMBER IN (
                '800007591','800007592','800007593','800007594','800007595','800007596','800007597','800007598',
                '800007599','800007600','800007601','800007602','800007603','800007604','800007605','800007606',
                '800007607','800007608','800007609','800007610','800007611','800007612','800007613','800007614',
                '800007615','800007616','800007617','800007618','800007619','800007620','800007621','800007622',
                '800007623','800007624','800007625','800007626','800007627','800007628','800007629','800007630',
                '800007631','800007632','800007633','800007634','800007635','800007636','800007637','800007638',
                '800007639','800007640','800007641','800007642','800007643','800007644','800007645','800007646')
             OR PREMIER_MANUFACTURER_ITEM_NUMBER IN (
                '1804225-08','1804225-12','1804225-15','1804225-18','1804225-23','1804225-28','1804225-33','1804225-38',
                '1804250-08','1804250-12','1804250-15','1804250-18','1804250-23','1804250-28','1804250-33','1804250-38',
                '1804275-08','1804275-12','1804275-15','1804275-18','1804275-23','1804275-28','1804275-33','1804275-38',
                '1804300-08','1804300-12','1804300-15','1804300-18','1804300-23','1804300-28','1804300-33','1804300-38',
                '1804325-08','1804325-12','1804325-15','1804325-18','1804325-23','1804325-28','1804325-33','1804325-38',
                '1804350-08','1804350-12','1804350-15','1804350-18','1804350-23','1804350-28','1804350-33','1804350-38',
                '1804400-08','1804400-12','1804400-15','1804400-18','1804400-23','1804400-28','1804400-33','1804400-38')
            )
        ) THEN INVOICED_QUANTITY ELSE 0 END) AS abbott_units

    FROM BRONZE.PREMIER.PO_HISTORY_ITEMS
    WHERE RECEIVING_STATUS_DESCRIPTION = 'Fully Received'
        AND INVOICE_MATCH_STATUS_DESCRIPTION = 'Matched'
        AND AUTHORIZED_DATE_AND_TIME BETWEEN '2021-11-01' AND '2024-12-31'
    GROUP BY MEASURE_PERIOD
),

bhca001_marketshare_calc AS (
    SELECT
        MEASURE_PERIOD,
        synergy_xd_units,
        megatron_units,
        balloon_units,
        boston_units,
        abbott_units,

        CASE WHEN (boston_units + abbott_units) = 0 THEN 0
             ELSE boston_units * 1.0 / (boston_units + abbott_units) END AS market_share,

        CASE WHEN (boston_units + abbott_units) > 0 AND boston_units * 1.0 / (boston_units + abbott_units) >= 0.80 THEN 'Market Share Met'
             ELSE 'Not Eligible' END AS rebate_eligibility,

        CASE WHEN (boston_units + abbott_units) > 0 AND boston_units * 1.0 / (boston_units + abbott_units) >= 0.80
             THEN (synergy_xd_units * 215) + (megatron_units * 150) + (balloon_units * 15)
             ELSE 0 END AS rebate_amount
    FROM bhca001_marketshare_raw
),

BH_CA_001_expected_rebate AS (
    SELECT
        'BH-CA-001' AS CONTRACT_NUMBER,
        'Quarterly' AS REBATE_FREQUENCY,
        'Market Share Commitment' AS REBATE_PRIMARY_TYPE,
        '2021-11-01' AS CONTRACT_START_DATE,
        '2024-12-31' AS CONTRACT_END_DATE,
        '2021-11-01' AS REBATE_START_DATE,
        '2024-12-31' AS REBATE_END_DATE,
        CASE WHEN CURRENT_DATE BETWEEN '2021-11-01' AND '2024-12-31' THEN 'Yes' ELSE 'No' END AS CONTRACT_ACTIVE_STATUS,
        CASE WHEN CURRENT_DATE BETWEEN '2021-11-01' AND '2024-12-31' THEN 'Yes' ELSE 'No' END AS REBATE_ACTIVE_STATUS,
        MEASURE_PERIOD,
        rebate_eligibility AS REBATE_TIER,
        boston_units AS TOTAL_ORDERED,
        rebate_amount AS REBATE_AMOUNT
    FROM bhca001_marketshare_calc
),
-----------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------
-- Contract: BH-CA-004 (Abbott Vascular Mitral Clip)
-- Rebate: Quarterly Per Unit Incentive Rebate based on Market Share

bhca004_marketshare_raw AS (
    SELECT
        DATE_TRUNC('QUARTER', AUTHORIZED_DATE_AND_TIME) AS MEASURE_PERIOD,
        SUM(CASE WHEN PREMIER_MANUFACTURER_ITEM_NUMBER IN ('TCG40100')
            OR ERP_ITEM_NUMBER IN ('800063084') THEN INVOICED_QUANTITY ELSE 0 END) AS triclip_units,
        SUM(CASE WHEN (
            --TEER items
            PREMIER_MANUFACTURER_ITEM_NUMBER IN ('MCG40100', 'TCG40100') 
            OR ERP_ITEM_NUMBER IN ('800002331', '800063084')
        ) THEN INVOICED_QUANTITY ELSE 0 END) AS abbott_teer_units,
        SUM(CASE WHEN (
            -- Competitor TEER items
            PREMIER_MANUFACTURER_ITEM_NUMBER IN ('PAS2MA') 
            OR ERP_ITEM_NUMBER IN ('800024660')
        ) THEN INVOICED_QUANTITY ELSE 0 END) AS competitor_teer_units,
        SUM(CASE WHEN (
            --TAVI items
            PREMIER_MANUFACTURER_ITEM_NUMBER IN ('NVRO-23','NVRO-25','NVRO-27','NVRO-29','NVRO-35','NVTR-23','NVTR-25','NVTR-27','NVTR-29') 
            OR ERP_ITEM_NUMBER IN ('800062887','800062888','800062889','800062890','800062891','800062883','800062884','800062885','800062886')
        ) THEN INVOICED_QUANTITY ELSE 0 END) AS abbott_tavi_units,
        SUM(CASE WHEN (
            --TAVI items
            PREMIER_MANUFACTURER_ITEM_NUMBER IN (
            --Edwards
            'S3URCM20A','S3URCM23A','S3URCM26A','S3URCM29A','9600CM20A','9600CM23A','9600CM26A','9600CM29A','S3UCM220A','S3UCM223A','S3UCM226A','9600CT20A',
            '9600CT23A','9600CT26A','9600CT29A','S3USTA120A','S3USTA123A','S3USTA126A',
            --Medtronic
            'EVOLUTFX-23','EVOLUTFX-26','EVOLUTFX-29','EVOLUTFX-34','EVPROPLUS-23US','EVPROPLUS-26US','EVPROPLUS-29US','EVPROPLUS-34US','EVOLUTR-34-US',
            'EVOLUTR-23-US','EVOLUTR-26-US','EVOLUTR-29-US','EVFXPLUS-23','EVFXPLUS-26','EVFXPLUS-29','EVFXPLUS-34')
            OR ERP_ITEM_NUMBER IN (
            --Edwards
            '800024660','800029115','800029116','800029117','800029118','840226938','840226939','840226940','800007099',
            '800007100','800007101','800006386','800006387','800006388',
            --Medtronic
            '800012491','800012493','800012492','800012494','800001181','800001182','800001183','800001184','840285474',
            '840204598','840204599','840204600','800065135','800065136','800065137','800065138')
        ) THEN INVOICED_QUANTITY ELSE 0 END) AS competitor_tavi_units
    FROM BRONZE.PREMIER.PO_HISTORY_ITEMS
    WHERE RECEIVING_STATUS_DESCRIPTION = 'Fully Received'
        AND INVOICE_MATCH_STATUS_DESCRIPTION = 'Matched'
        AND AUTHORIZED_DATE_AND_TIME BETWEEN '2024-07-01' AND '2026-06-30'
    GROUP BY MEASURE_PERIOD
),

bhca004_calc AS (
    SELECT
        MEASURE_PERIOD,
        triclip_units,
        abbott_teer_units,
        competitor_teer_units,
        abbott_tavi_units,
        abbott_teer_units + competitor_teer_units AS total_teer_units,
        CASE 
            WHEN (abbott_teer_units + competitor_teer_units) = 0 THEN 0
            ELSE abbott_teer_units * 1.0 / (abbott_teer_units + competitor_teer_units)
        END AS teer_market_share,
        CASE 
            WHEN (abbott_teer_units + competitor_teer_units) > 0 
               AND abbott_teer_units * 1.0 / (abbott_teer_units + competitor_teer_units) >= 0.90  
               AND abbott_tavi_units * 1.0 / (abbott_tavi_units + competitor_tavi_units) >= 0.15  
               THEN triclip_units * 6000
            WHEN (abbott_teer_units + competitor_teer_units) > 0 
                AND abbott_teer_units * 1.0 / (abbott_teer_units + competitor_teer_units) >= 0.90 
                THEN triclip_units * 4500
            ELSE 0
        END AS rebate_amount,
        CASE 
            WHEN (abbott_teer_units + competitor_teer_units) > 0 
                AND abbott_teer_units * 1.0 / (abbott_teer_units + competitor_teer_units) >= 0.90 
                AND abbott_tavi_units * 1.0 / (abbott_tavi_units + competitor_tavi_units) >= 0.15  
                THEN 'Tier 2'
            WHEN (abbott_teer_units + competitor_teer_units) > 0 
                AND abbott_teer_units * 1.0 / (abbott_teer_units + competitor_teer_units) >= 0.90 
                THEN 'Tier 1'
            ELSE 'Not Eligible'
        END AS rebate_tier

    FROM bhca004_marketshare_raw
),

BH_CA_004_expected_rebate AS (
    SELECT
        'BH-CA-004' AS CONTRACT_NUMBER,
        'Quarterly' AS REBATE_FREQUENCY,
        'Market Share Commitment' AS REBATE_PRIMARY_TYPE,
        '2024-07-01' AS CONTRACT_START_DATE,
        '2026-06-30' AS CONTRACT_END_DATE,
        '2024-07-01' AS REBATE_START_DATE,
        '2026-06-30' AS REBATE_END_DATE,
        CASE WHEN CURRENT_DATE BETWEEN '2024-07-01' AND '2026-06-30' THEN 'Yes' ELSE 'No' END AS CONTRACT_ACTIVE_STATUS,
        CASE WHEN CURRENT_DATE BETWEEN '2024-07-01' AND '2026-06-30' THEN 'Yes' ELSE 'No' END AS REBATE_ACTIVE_STATUS,
        MEASURE_PERIOD,
        rebate_tier,
        abbott_teer_units AS TOTAL_ORDERED,
        rebate_amount
    FROM bhca004_calc
),

COMBINED as (

SELECT * FROM BH_CA_013_expected_rebate

UNION 

SELECT * FROM BH_CA_013_expected_rebate_committment

UNION

SELECT * FROM CCH_CA_013_expected_rebate

UNION 

SELECT * FROM CCH_CA_016_expected_rebate

UNION 

SELECT * FROM CCH_CA_012_expected_rebate

UNION 

SELECT * FROM BH_CA_037_expected_rebate

UNION 

SELECT * FROM BH_OR_045_expected_rebate 

UNION 

SELECT * FROM BH_CA_034_expected_rebate 

UNION 

SELECT * FROM BH_CA_034_expected_rebate_annual

UNION

SELECT * FROM MS7940EX_expected_rebate

UNION

SELECT * FROM BH_CA_009_expected_rebate

UNION

SELECT * FROM BH_CA_001_expected_rebate

UNION

SELECT * FROM BH_CA_004_expected_rebate

)

SELECT * FROM COMBINED