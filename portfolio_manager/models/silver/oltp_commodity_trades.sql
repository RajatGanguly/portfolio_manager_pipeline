select
    {{ silver_cast('trade_id', 'bigint') }} as trade_id,
    {{ silver_text('account_number') }} as account_number,
    {{ silver_text('commodity_code', true) }} as commodity_code,
    {{ silver_text('contract_month', true) }} as contract_month,
    {{ silver_text('side', true) }} as side,
    {{ silver_cast('lots', 'double') }} as lots,
    {{ silver_cast('contract_multiplier', 'double') }} as contract_multiplier,
    {{ silver_cast('trade_price', 'double') }} as trade_price,
    {{ silver_text('currency', true) }} as currency,
    {{ silver_cast('insert_time', 'timestamp') }} as insert_time
from {{ source('bronze', 'oltp_commodity_trades') }}