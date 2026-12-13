select
    {{ silver_cast('trade_id', 'bigint') }} as trade_id,
    {{ silver_text('account_number') }} as account_number,
    {{ silver_text('currency_pair', true) }} as currency_pair,
    {{ silver_cast('base_notional', 'double') }} as base_notional,
    {{ silver_cast('contract_rate', 'double') }} as contract_rate,
    {{ silver_cast('value_date', 'date') }} as value_date,
    {{ silver_text('instrument_type', true) }} as instrument_type,
    {{ silver_cast('insert_time', 'timestamp') }} as insert_time
from {{ source('bronze', 'oltp_fx_trades') }}