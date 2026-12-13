select
    {{ silver_cast('trade_id', 'bigint') }} as trade_id,
    {{ silver_text('account_number') }} as account_number,
    {{ silver_text('isin', true) }} as isin,
    {{ silver_text('issuer_rating', true) }} as issuer_rating,
    {{ silver_cast('notional_amount', 'double') }} as notional_amount,
    {{ silver_cast('clean_price', 'double') }} as clean_price,
    {{ silver_cast('coupon_rate', 'double') }} as coupon_rate,
    {{ silver_cast('maturity_date', 'date') }} as maturity_date,
    {{ silver_cast('modified_duration', 'double') }} as modified_duration,
    {{ silver_text('currency', true) }} as currency,
    {{ silver_cast('insert_time', 'timestamp') }} as insert_time
from {{ source('bronze', 'oltp_fixed_income_trades') }}