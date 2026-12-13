{% test positive_value(model, column_name) %}
    select *
    from {{ model }}
    where {{ column_name }} is not null
      and {{ column_name }} <= 0
{% endtest %}

{% test non_negative_value(model, column_name) %}
    select *
    from {{ model }}
    where {{ column_name }} is not null
      and {{ column_name }} < 0
{% endtest %}

{% test non_zero_value(model, column_name) %}
    select *
    from {{ model }}
    where {{ column_name }} is not null
      and {{ column_name }} = 0
{% endtest %}

{% test numeric_range(model, column_name, minimum, maximum) %}
    select *
    from {{ model }}
    where {{ column_name }} is not null
      and ({{ column_name }} < {{ minimum }} or {{ column_name }} > {{ maximum }})
{% endtest %}

{% test unique_combination(model, columns) %}
  select {{ columns | join(', ') }}
  from {{ model }}
  group by {{ columns | join(', ') }}
  having count(*) > 1
{% endtest %}

{% test valid_ohlc(model) %}
    select *
    from {{ model }}
    where lowest_rate > highest_rate
       or lowest_rate > open_rate
       or lowest_rate > closing_rate
       or highest_rate < open_rate
       or highest_rate < closing_rate
{% endtest %}

    {% test valid_var_metrics(model, columns) %}
      select *
      from {{ model }}
      where
      {% for column in columns %}
        {{ column }} is null or {{ column }} < 0
        {% if not loop.last %}or{% endif %}
      {% endfor %}
    {% endtest %}

    {% test position_coverage_consistent(model) %}
      select *
      from {{ model }}
      where priced_position_count + unpriced_position_count <> total_position_count
    {% endtest %}