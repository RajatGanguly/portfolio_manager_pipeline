select
    {{ silver_cast('trade_id', 'bigint') }} as trade_id,
    {{ silver_text('account_number') }} as account_number,
    {{ silver_text('underlying_asset', true) }} as underlying_asset,
    {{ silver_text('option_type', true) }} as option_type,
    {{ silver_text('side', true) }} as side,
    {{ silver_cast('contracts', 'double') }} as contracts,
    {{ silver_cast('strike_price', 'double') }} as strike_price,
    {{ silver_cast('expiry_date', 'date') }} as expiry_date,
    {{ silver_cast('implied_vol', 'double') }} as implied_vol,
    {{ silver_cast('delta', 'double') }} as delta,
    {{ silver_cast('gamma', 'double') }} as gamma,
    {{ silver_cast('vega', 'double') }} as vega,
    {{ silver_text('currency', true) }} as currency,
    {{ silver_cast('insert_time', 'timestamp') }} as insert_time
from {{ source('bronze', 'oltp_options_trades') }}