-- Base template for unit-based rebates
{% macro unit_based_rebate(config) %}
{{ config.contract_id }}_aggregated_data AS (
    SELECT
        {{ period_expression(config.frequency) }} AS MEASURE_PERIOD,
        SUM(ORDERED_QUANTITY) AS TOTAL_ORDERED
    FROM BRONZE.PREMIER.PO_HISTORY_ITEMS
    WHERE RECEIVING_STATUS_DESCRIPTION = 'Fully Received'
        AND INVOICE_MATCH_STATUS_DESCRIPTION = 'Matched'
        AND AUTHORIZED_DATE_AND_TIME >= '{{ config.rebate_start_date }}'
        AND AUTHORIZED_DATE_AND_TIME <= '{{ config.rebate_end_date }}'
        {{ item_filter(config.products) }}
    GROUP BY MEASURE_PERIOD
)
{% endmacro %}

-- Base template for commitment-based rebates
{% macro commitment_based_rebate(config) %}
{{ config.contract_id }}_commitment_data AS (
    SELECT
        {{ period_expression(config.frequency) }} AS MEASURE_PERIOD,
        SUM(ORDERED_QUANTITY) AS TOTAL_ORDERED
    FROM BRONZE.PREMIER.PO_HISTORY_ITEMS
    WHERE RECEIVING_STATUS_DESCRIPTION = 'Fully Received'
        AND INVOICE_MATCH_STATUS_DESCRIPTION = 'Matched'
        AND AUTHORIZED_DATE_AND_TIME >= '{{ config.rebate_start_date }}'
        AND AUTHORIZED_DATE_AND_TIME <= '{{ config.rebate_end_date }}'
        {{ item_filter(config.products) }}
    GROUP BY MEASURE_PERIOD
)
{% endmacro %}

-- Base template for market share-based rebates
{% macro market_share_based_rebate(config) %}
{{ config.contract_id }}_market_share_data AS (
    SELECT
        {{ period_expression(config.frequency) }} AS MEASURE_PERIOD,
        SUM(ORDERED_QUANTITY) AS TOTAL_ORDERED
    FROM BRONZE.PREMIER.PO_HISTORY_ITEMS
    WHERE RECEIVING_STATUS_DESCRIPTION = 'Fully Received'
        AND INVOICE_MATCH_STATUS_DESCRIPTION = 'Matched'
        AND AUTHORIZED_DATE_AND_TIME >= '{{ config.rebate_start_date }}'
        AND AUTHORIZED_DATE_AND_TIME <= '{{ config.rebate_end_date }}'
        {{ item_filter(config.products) }}
    GROUP BY MEASURE_PERIOD
)
{% endmacro %}

-- Proposed SQL schema for rebate management
-- Contract metadata
CREATE TABLE rebate_contracts (
    contract_id VARCHAR PRIMARY KEY,
    customer_name VARCHAR,
    start_date DATE,
    end_date DATE,
    rebate_start_date DATE,
    rebate_end_date DATE
);

-- Rebate definitions
CREATE TABLE rebate_definitions (
    rebate_id VARCHAR PRIMARY KEY,
    contract_id VARCHAR,
    rebate_type ENUM('unit_based', 'commitment', 'market_share'),
    frequency ENUM('quarterly', 'semi_annual', 'annual'),
    calculation_method JSON -- stores specific logic
);

-- Product mappings
CREATE TABLE rebate_products (
    rebate_id VARCHAR,
    item_type ENUM('premier', 'erp'),
    item_number VARCHAR
);

-- Tier definitions
CREATE TABLE rebate_tiers (
    rebate_id VARCHAR,
    tier_name VARCHAR,
    threshold_value DECIMAL,
    rebate_amount DECIMAL,
    tier_order INT
);