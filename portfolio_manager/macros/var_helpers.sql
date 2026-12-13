{% macro historical_var(pnl_expression, tail_probability) -%}
    greatest(
        cast(0 as double),
        -percentile_approx({{ pnl_expression }}, {{ tail_probability }}, 10000)
    )
{%- endmacro %}