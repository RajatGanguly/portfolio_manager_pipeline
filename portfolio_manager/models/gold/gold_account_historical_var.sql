with account_var_by_class as (
    select
        account_number,
        asset_class,
        {{ historical_var("case when horizon_days = 1 then pnl_base_currency end", '0.05') }} as var_95_1d,
        {{ historical_var("case when horizon_days = 1 then pnl_base_currency end", '0.01') }} as var_99_1d,
        {{ historical_var("case when horizon_days = 10 then pnl_base_currency end", '0.05') }} as var_95_10d,
        {{ historical_var("case when horizon_days = 10 then pnl_base_currency end", '0.01') }} as var_99_10d
    from {{ ref('gold_account_var_scenarios') }}
    group by account_number, asset_class
),

account_var_wide as (
    select
        account_number,
        max(case when asset_class = 'equity' then var_95_1d end) as equity_var_95_1d,
        max(case when asset_class = 'equity' then var_99_1d end) as equity_var_99_1d,
        max(case when asset_class = 'equity' then var_95_10d end) as equity_var_95_10d,
        max(case when asset_class = 'equity' then var_99_10d end) as equity_var_99_10d,
        max(case when asset_class = 'fixed_income' then var_95_1d end) as fixed_income_var_95_1d,
        max(case when asset_class = 'fixed_income' then var_99_1d end) as fixed_income_var_99_1d,
        max(case when asset_class = 'fixed_income' then var_95_10d end) as fixed_income_var_95_10d,
        max(case when asset_class = 'fixed_income' then var_99_10d end) as fixed_income_var_99_10d,
        max(case when asset_class = 'fx' then var_95_1d end) as fx_var_95_1d,
        max(case when asset_class = 'fx' then var_99_1d end) as fx_var_99_1d,
        max(case when asset_class = 'fx' then var_95_10d end) as fx_var_95_10d,
        max(case when asset_class = 'fx' then var_99_10d end) as fx_var_99_10d,
        max(case when asset_class = 'commodity' then var_95_1d end) as commodity_var_95_1d,
        max(case when asset_class = 'commodity' then var_99_1d end) as commodity_var_99_1d,
        max(case when asset_class = 'commodity' then var_95_10d end) as commodity_var_95_10d,
        max(case when asset_class = 'commodity' then var_99_10d end) as commodity_var_99_10d,
        max(case when asset_class = 'options' then var_95_1d end) as options_var_95_1d,
        max(case when asset_class = 'options' then var_99_1d end) as options_var_99_1d,
        max(case when asset_class = 'options' then var_95_10d end) as options_var_95_10d,
        max(case when asset_class = 'options' then var_99_10d end) as options_var_99_10d,
        max(case when asset_class = 'portfolio_total' then var_95_1d end) as portfolio_var_95_1d,
        max(case when asset_class = 'portfolio_total' then var_99_1d end) as portfolio_var_99_1d,
        max(case when asset_class = 'portfolio_total' then var_95_10d end) as portfolio_var_95_10d,
        max(case when asset_class = 'portfolio_total' then var_99_10d end) as portfolio_var_99_10d
    from account_var_by_class
    group by account_number
),

account_coverage as (
    select
        account_number,
        max(priced_position_count) as priced_position_count,
        max(unpriced_position_count) as unpriced_position_count,
        max(total_position_count) as total_position_count,
        count(distinct case when horizon_days = 1 then scenario_date end) as historical_scenarios_1d,
        count(distinct case when horizon_days = 10 then scenario_date end) as historical_scenarios_10d
    from {{ ref('gold_account_var_scenarios') }}
    group by account_number
)

select
    account.account_number,
    account.desk_name,
    account.book_type,
    account.base_currency,
    coalesce(coverage.priced_position_count, 0) as priced_position_count,
    coalesce(coverage.unpriced_position_count, 0) as unpriced_position_count,
    coalesce(coverage.total_position_count, 0) as total_position_count,
    case
        when coalesce(coverage.total_position_count, 0) = 0 then cast(100 as double)
        else 100.0 * coverage.priced_position_count / coverage.total_position_count
    end as position_history_coverage_pct,
    case
        when coalesce(coverage.unpriced_position_count, 0) = 0 then 'COMPLETE'
        else 'INCOMPLETE'
    end as pricing_status,
    coalesce(coverage.historical_scenarios_1d, 0) as historical_scenarios_1d,
    coalesce(coverage.historical_scenarios_10d, 0) as historical_scenarios_10d,
    coalesce(risk.equity_var_95_1d, 0.0) as equity_var_95_1d,
    coalesce(risk.equity_var_99_1d, 0.0) as equity_var_99_1d,
    coalesce(risk.equity_var_95_10d, 0.0) as equity_var_95_10d,
    coalesce(risk.equity_var_99_10d, 0.0) as equity_var_99_10d,
    coalesce(risk.fixed_income_var_95_1d, 0.0) as fixed_income_var_95_1d,
    coalesce(risk.fixed_income_var_99_1d, 0.0) as fixed_income_var_99_1d,
    coalesce(risk.fixed_income_var_95_10d, 0.0) as fixed_income_var_95_10d,
    coalesce(risk.fixed_income_var_99_10d, 0.0) as fixed_income_var_99_10d,
    coalesce(risk.fx_var_95_1d, 0.0) as fx_var_95_1d,
    coalesce(risk.fx_var_99_1d, 0.0) as fx_var_99_1d,
    coalesce(risk.fx_var_95_10d, 0.0) as fx_var_95_10d,
    coalesce(risk.fx_var_99_10d, 0.0) as fx_var_99_10d,
    coalesce(risk.commodity_var_95_1d, 0.0) as commodity_var_95_1d,
    coalesce(risk.commodity_var_99_1d, 0.0) as commodity_var_99_1d,
    coalesce(risk.commodity_var_95_10d, 0.0) as commodity_var_95_10d,
    coalesce(risk.commodity_var_99_10d, 0.0) as commodity_var_99_10d,
    coalesce(risk.options_var_95_1d, 0.0) as options_var_95_1d,
    coalesce(risk.options_var_99_1d, 0.0) as options_var_99_1d,
    coalesce(risk.options_var_95_10d, 0.0) as options_var_95_10d,
    coalesce(risk.options_var_99_10d, 0.0) as options_var_99_10d,
    coalesce(risk.portfolio_var_95_1d, 0.0) as portfolio_var_95_1d,
    coalesce(risk.portfolio_var_99_1d, 0.0) as portfolio_var_99_1d,
    coalesce(risk.portfolio_var_95_10d, 0.0) as portfolio_var_95_10d,
    coalesce(risk.portfolio_var_99_10d, 0.0) as portfolio_var_99_10d
from {{ ref('accounts') }} as account
left join account_var_wide as risk
    on account.account_number = risk.account_number
left join account_coverage as coverage
    on account.account_number = coverage.account_number