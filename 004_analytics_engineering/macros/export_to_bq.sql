
{% macro export_monthly_revenue_to_bq() %}
    {% set project_id = env_var('GCP_PROJECT_ID') %}
    {% set sql %}
        INSTALL bigquery FROM community;
        LOAD bigquery;
        ATTACH 'project={{ project_id }}' AS bq (TYPE bigquery);
        CREATE OR REPLACE TABLE bq.zoomcamp.fct_monthly_revenue AS
        SELECT * REPLACE (CAST(total_passengers AS BIGINT) AS total_passengers)
        FROM {{ target.schema }}.fct_monthly_revenue;
    {% endset %}
    {% do run_query(sql) %}
{% endmacro %}