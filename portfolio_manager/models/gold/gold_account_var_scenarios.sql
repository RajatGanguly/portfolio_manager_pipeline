with accounts as (
    select account_number, base_currency
    from {{ ref('accounts') }}
),

fx_source as (
    select
        upper(trim(asset_name)) as currency_pair,
        trade_date,
        closing_rate
    from {{ ref('hist_fx_rates') }}
    where closing_rate > 0
),

fx_currency_levels_raw as (
    select
        trade_date,
        element_at(split(currency_pair, '/'), 1) as currency,
        closing_rate as usd_per_currency
    from fx_source
    where element_at(split(currency_pair, '/'), 2) = 'USD'

    union all

    select
        trade_date,
        element_at(split(currency_pair, '/'), 2) as currency,
        1.0 / nullif(closing_rate, 0) as usd_per_currency
    from fx_source
    where element_at(split(currency_pair, '/'), 1) = 'USD'

    union all

    select distinct trade_date, 'USD' as currency, cast(1 as double) as usd_per_currency
    from fx_source
),

fx_currency_levels as (
    select trade_date, currency, max(usd_per_currency) as usd_per_currency
    from fx_currency_levels_raw
    where usd_per_currency is not null
    group by trade_date, currency
),

fx_currency_lags as (
    select
        trade_date,
        currency,
        usd_per_currency,
        lag(usd_per_currency, 1) over (partition by currency order by trade_date) as usd_lag_1d,
        lag(usd_per_currency, 10) over (partition by currency order by trade_date) as usd_lag_10d
    from fx_currency_levels
),

fx_currency_scenarios as (
    select
        trade_date,
        currency,
        1 as horizon_days,
        usd_per_currency / nullif(usd_lag_1d, 0) - 1 as fx_return
    from fx_currency_lags
    where usd_lag_1d is not null

    union all

    select
        trade_date,
        currency,
        10 as horizon_days,
        usd_per_currency / nullif(usd_lag_10d, 0) - 1 as fx_return
    from fx_currency_lags
    where usd_lag_10d is not null
),

latest_currency_levels_ranked as (
    select
        currency,
        usd_per_currency,
        row_number() over (partition by currency order by trade_date desc) as row_num
    from fx_currency_levels
),

latest_currency_levels as (
    select currency, usd_per_currency
    from latest_currency_levels_ranked
    where row_num = 1
),

asset_history as (
    select 'equity' as asset_class, upper(trim(asset_name)) as asset_key, trade_date, closing_rate
    from {{ ref('hist_equity_rates') }}

    union all

    select 'fixed_income', upper(trim(asset_name)), trade_date, closing_rate
    from {{ ref('hist_fixed_income_rates') }}

    union all

    select 'commodity', upper(trim(asset_name)), trade_date, closing_rate
    from {{ ref('hist_commodity_rates') }}

    union all

    select 'options', upper(trim(asset_name)), trade_date, closing_rate
    from {{ ref('hist_options_rates') }}
),

asset_history_lags as (
    select
        asset_class,
        asset_key,
        trade_date,
        closing_rate,
        lag(closing_rate, 1) over (
            partition by asset_class, asset_key order by trade_date
        ) as close_lag_1d,
        lag(closing_rate, 10) over (
            partition by asset_class, asset_key order by trade_date
        ) as close_lag_10d
    from asset_history
    where closing_rate > 0
),

asset_market_scenarios as (
    select
        asset_class,
        asset_key,
        trade_date,
        1 as horizon_days,
        closing_rate / nullif(close_lag_1d, 0) - 1 as asset_return
    from asset_history_lags
    where close_lag_1d is not null

    union all

    select
        asset_class,
        asset_key,
        trade_date,
        10 as horizon_days,
        closing_rate / nullif(close_lag_10d, 0) - 1 as asset_return
    from asset_history_lags
    where close_lag_10d is not null
),

asset_market_keys as (
    select distinct asset_class, asset_key
    from asset_market_scenarios
),

option_history_ranked as (
    select
        asset_key,
        closing_rate,
        row_number() over (partition by asset_key order by trade_date desc) as row_num
    from asset_history
    where asset_class = 'options'
),

latest_option_premiums as (
    select asset_key, closing_rate
    from option_history_ranked
    where row_num = 1
),

fx_pair_levels as (
    select
        base.trade_date,
        concat(base.currency, '/', quote.currency) as asset_key,
        base.usd_per_currency / nullif(quote.usd_per_currency, 0) as pair_rate
    from fx_currency_levels as base
    inner join fx_currency_levels as quote
        on base.trade_date = quote.trade_date
       and base.currency <> quote.currency
),

fx_pair_lags as (
    select
        trade_date,
        asset_key,
        pair_rate,
        lag(pair_rate, 1) over (partition by asset_key order by trade_date) as rate_lag_1d,
        lag(pair_rate, 10) over (partition by asset_key order by trade_date) as rate_lag_10d
    from fx_pair_levels
),

fx_pair_scenarios as (
    select
        trade_date,
        asset_key,
        1 as horizon_days,
        pair_rate - rate_lag_1d as rate_change
    from fx_pair_lags
    where rate_lag_1d is not null

    union all

    select
        trade_date,
        asset_key,
        10 as horizon_days,
        pair_rate - rate_lag_10d as rate_change
    from fx_pair_lags
    where rate_lag_10d is not null
),

fx_pair_keys as (
    select distinct asset_key
    from fx_pair_scenarios
),

positions as (
    select
        account_number,
        'equity' as asset_class,
        upper(trim(ticker)) as asset_key,
        upper(trim(currency)) as native_currency,
        case when side = 'BUY' then 1.0 else -1.0 end * quantity * execution_price as local_exposure,
        cast(null as double) as fx_base_notional,
        cast(null as string) as fx_quote_currency
    from {{ ref('oltp_equity_trades') }}

    union all

    select
        account_number,
        'fixed_income',
        upper(trim(isin)),
        upper(trim(currency)),
        notional_amount * clean_price / 100.0,
        cast(null as double),
        cast(null as string)
    from {{ ref('oltp_fixed_income_trades') }}

    union all

    select
        account_number,
        'commodity',
        upper(trim(commodity_code)),
        upper(trim(currency)),
        case when side = 'BUY' then 1.0 else -1.0 end * lots * contract_multiplier * trade_price,
        cast(null as double),
        cast(null as string)
    from {{ ref('oltp_commodity_trades') }}

    union all

    select
        trade.account_number,
        'options',
        concat(regexp_replace(upper(trim(trade.underlying_asset)), '[^A-Z0-9]', ''), '_ATM_30D'),
        upper(trim(trade.currency)),
        case when trade.side = 'BUY' then 1.0 else -1.0 end
            * trade.contracts * premium.closing_rate,
        cast(null as double),
        cast(null as string)
    from {{ ref('oltp_options_trades') }} as trade
    left join latest_option_premiums as premium
        on concat(regexp_replace(upper(trim(trade.underlying_asset)), '[^A-Z0-9]', ''), '_ATM_30D')
            = premium.asset_key

    union all

    select
        account_number,
        'fx',
        upper(trim(currency_pair)),
        cast(null as string),
        cast(null as double),
        base_notional,
        element_at(split(upper(trim(currency_pair)), '/'), 2)
    from {{ ref('oltp_fx_trades') }}
),

position_pricing as (
    select
        position.*,
        account.base_currency,
        case
            when position.asset_class = 'fx'
                then case
                    when pair.asset_key is not null
                     and quote_ccy.currency is not null
                     and base_ccy.currency is not null then 1
                    else 0
                end
            else case
                when market.asset_key is not null
                 and native_ccy.currency is not null
                 and base_ccy.currency is not null then 1
                else 0
            end
        end as is_priced
    from positions as position
    inner join accounts as account
        on position.account_number = account.account_number
    left join asset_market_keys as market
        on position.asset_class = market.asset_class
       and position.asset_key = market.asset_key
    left join fx_pair_keys as pair
        on position.asset_class = 'fx'
       and position.asset_key = pair.asset_key
    left join latest_currency_levels as native_ccy
        on position.native_currency = native_ccy.currency
    left join latest_currency_levels as quote_ccy
        on position.fx_quote_currency = quote_ccy.currency
    left join latest_currency_levels as base_ccy
        on account.base_currency = base_ccy.currency
),

position_coverage as (
    select
        account_number,
        count(*) as total_position_count,
        sum(is_priced) as priced_position_count
    from position_pricing
    group by account_number
),

non_fx_position_scenarios as (
    select
        position.account_number,
        position.asset_class,
        market.trade_date as scenario_date,
        market.horizon_days,
        position.local_exposure
            * native_latest.usd_per_currency / nullif(base_latest.usd_per_currency, 0)
            * (
                (1 + market.asset_return)
                * (1 + native_scenario.fx_return)
                / nullif(1 + base_scenario.fx_return, 0)
                - 1
            ) as pnl_base_currency
    from position_pricing as position
    inner join accounts as account
        on position.account_number = account.account_number
    inner join asset_market_scenarios as market
        on position.asset_class = market.asset_class
       and position.asset_key = market.asset_key
    inner join latest_currency_levels as native_latest
        on position.native_currency = native_latest.currency
    inner join latest_currency_levels as base_latest
        on account.base_currency = base_latest.currency
    inner join fx_currency_scenarios as native_scenario
        on market.trade_date = native_scenario.trade_date
       and market.horizon_days = native_scenario.horizon_days
       and position.native_currency = native_scenario.currency
    inner join fx_currency_scenarios as base_scenario
        on market.trade_date = base_scenario.trade_date
       and market.horizon_days = base_scenario.horizon_days
       and account.base_currency = base_scenario.currency
    where position.asset_class <> 'fx'
      and position.is_priced = 1
),

fx_position_scenarios as (
    select
        position.account_number,
        'fx' as asset_class,
        market.trade_date as scenario_date,
        market.horizon_days,
        position.fx_base_notional
            * market.rate_change
            * quote_level.usd_per_currency / nullif(base_level.usd_per_currency, 0)
            as pnl_base_currency
    from position_pricing as position
    inner join accounts as account
        on position.account_number = account.account_number
    inner join fx_pair_scenarios as market
        on position.asset_key = market.asset_key
    inner join fx_currency_levels as quote_level
        on market.trade_date = quote_level.trade_date
       and position.fx_quote_currency = quote_level.currency
    inner join fx_currency_levels as base_level
        on market.trade_date = base_level.trade_date
       and account.base_currency = base_level.currency
    where position.asset_class = 'fx'
      and position.is_priced = 1
),

position_scenarios as (
    select * from non_fx_position_scenarios
    union all
    select * from fx_position_scenarios
),

class_scenario_pnl as (
    select
        account_number,
        asset_class,
        scenario_date,
        horizon_days,
        sum(pnl_base_currency) as pnl_base_currency
    from position_scenarios
    group by account_number, asset_class, scenario_date, horizon_days
),

scenario_dates as (
    select distinct trade_date as scenario_date, horizon_days
    from fx_currency_scenarios
),

asset_classes as (
    select 'equity' as asset_class
    union all select 'fixed_income'
    union all select 'fx'
    union all select 'commodity'
    union all select 'options'
),

account_class_scenario_grid as (
    select
        account.account_number,
        scenario.scenario_date,
        scenario.horizon_days,
        asset_class.asset_class
    from accounts as account
    cross join scenario_dates as scenario
    cross join asset_classes as asset_class
),

class_scenario_panel as (
    select
        grid.account_number,
        grid.scenario_date,
        grid.horizon_days,
        grid.asset_class,
        coalesce(pnl.pnl_base_currency, cast(0 as double)) as pnl_base_currency
    from account_class_scenario_grid as grid
    left join class_scenario_pnl as pnl
        on grid.account_number = pnl.account_number
       and grid.scenario_date = pnl.scenario_date
       and grid.horizon_days = pnl.horizon_days
       and grid.asset_class = pnl.asset_class
),

portfolio_scenario_panel as (
    select
        account_number,
        scenario_date,
        horizon_days,
        'portfolio_total' as asset_class,
        sum(pnl_base_currency) as pnl_base_currency
    from class_scenario_panel
    group by account_number, scenario_date, horizon_days
),

all_scenario_rows as (
    select * from class_scenario_panel
    union all
    select * from portfolio_scenario_panel
)

select
    scenario.account_number,
    scenario.scenario_date,
    scenario.horizon_days,
    scenario.asset_class,
    scenario.pnl_base_currency,
    coalesce(coverage.priced_position_count, 0) as priced_position_count,
    coalesce(coverage.total_position_count, 0) as total_position_count,
    coalesce(coverage.total_position_count, 0)
        - coalesce(coverage.priced_position_count, 0) as unpriced_position_count
from all_scenario_rows as scenario
left join position_coverage as coverage
    on scenario.account_number = coverage.account_number