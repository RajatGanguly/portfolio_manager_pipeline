select
    {{ silver_cast('trade_id', 'bigint') }} as trade_id,
    {{ silver_text('account_number') }} as account_number,
    {{ silver_text('ticker', true) }} as ticker,
    {{ silver_text('exchange', true) }} as exchange,
    {{ silver_text('side', true) }} as side,
    {{ silver_cast('quantity', 'double') }} as quantity,
    {{ silver_cast('execution_price', 'double') }} as execution_price,
    {{ silver_text('currency', true) }} as currency,
    {{ silver_cast('beta', 'double') }} as beta,
    {{ silver_cast('insert_time', 'timestamp') }} as insert_time
from {{ source('bronze', 'oltp_equity_trades') }}