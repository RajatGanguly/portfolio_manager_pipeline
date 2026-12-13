select
    {{ silver_text('account_number') }} as account_number,
    {{ silver_text('desk_name') }} as desk_name,
    {{ silver_text('base_currency', true) }} as base_currency,
    {{ silver_text('book_type', true) }} as book_type,
    {{ silver_cast('insert_time', 'timestamp') }} as insert_time
from {{ source('bronze', 'accounts') }}