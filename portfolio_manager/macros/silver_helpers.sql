{% macro silver_text(expression, uppercase=false) -%}
    {%- set cleaned = "trim(cast(" ~ expression ~ " as string))" -%}
    {%- if uppercase -%}
        {%- set cleaned = "upper(" ~ cleaned ~ ")" -%}
    {%- endif -%}
    nullif({{ cleaned }}, '')
{%- endmacro %}

{% macro silver_cast(expression, data_type) -%}
    try_cast({{ expression }} as {{ data_type }})
{%- endmacro %}

{% macro silver_history_rates(source_table) %}
    select
        {{ silver_cast('hist_id', 'bigint') }} as hist_id,
        {{ silver_text('asset_name', true) }} as asset_name,
        {{ silver_cast('trade_date', 'date') }} as trade_date,
        {{ silver_cast('open_rate', 'double') }} as open_rate,
        {{ silver_cast('closing_rate', 'double') }} as closing_rate,
        {{ silver_cast('highest_rate', 'double') }} as highest_rate,
        {{ silver_cast('lowest_rate', 'double') }} as lowest_rate
    from {{ source('bronze', source_table) }}
{% endmacro %}

{% macro generate_schema_name(custom_schema_name, node) -%}
    {%- if custom_schema_name is none -%}
        {{ target.schema }}
    {%- else -%}
        {{ custom_schema_name | trim }}
    {%- endif -%}
{%- endmacro %}